#!/usr/bin/env python3
"""Update every repo in corpus/ to the latest commit of its default branch.

Reads and rewrites sources.json, then regenerates SOURCES.md and the repo list in
README.md. Upstream code is only copied, never run. A repo is held back, keeping
its current copy, when the new version changes a license, looks unsafe or loses
most of its files. A person then has to look at it.

To add a repo, give it an entry in sources.json with folder, repo, group, license
and license_file, then run this script with its folder name. The weekly job never
adds a repo by itself.

Usage: python3 -I scripts/update_corpus.py [folder ...]
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CORPUS = ROOT / "corpus"
MAX_FILE = 5_000_000

OTHER_CLOUDS = {"azure", "azurerm", "entra-id", "gcp", "google", "oracle", "alicloud", "aliyun",
                "tencentcloud", "huaweicloud", "kubernetes", "k8s"}
TERRAFORM = (".tf", ".tf.json", ".tfvars", ".terraform.lock.hcl")
LOADED = (".json", ".tpl", ".tftpl", ".yaml", ".yml", ".policy")
LOAD_CALL = re.compile(r'(?:templatefile|file)\(\s*"((?:[^"\\]|\\.)+)"')
LICENSE = re.compile(r"(?i)^(licen[cs]e|copying|notice)")

# Anything here that the current copy doesn't already contain holds the repo back.
UNSAFE = {
    "possible live AWS key": r"\b(?:AKIA|ASIA)(?!IOSFODNN7)[A-Z0-9]{16}\b",
    "private key": r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    "GitHub token": r"\b(?:gh[pousr]_|github_pat_)[A-Za-z0-9_]{30,}",
    "Slack token or webhook": r"xox[baprs]-[A-Za-z0-9-]{10,}|hooks\.slack\.com/services/T\w+/B\w+/\w+",
    "Google API key": r"\bAIza[0-9A-Za-z_-]{35}\b",
    "Stripe live key": r"\b[sr]k_live_[0-9A-Za-z]{16,}",
    "download piped to a shell": r"(?:curl|wget)[^\n|]*\|\s*(?:sudo\s+)?(?:ba)?sh\b",
    "decoded text run as a command": r"base64\s+(?:-d|--decode)[^\n]*\|\s*(?:sudo\s+)?(?:ba)?sh\b",
    "reverse shell": r"/dev/tcp/|\bnc\s+-e\b",
    "crypto miner": r"(?i)xmrig|stratum\+tcp|coinhive",
    "hidden characters": "[\u202a-\u202e\u2066-\u2069\u200b-\u200d]",
}


def is_cloudformation(path):
    if path.suffix not in (".yaml", ".yml", ".json", ".template") or path.stat().st_size > MAX_FILE:
        return False
    text = path.read_text(errors="ignore")
    if re.search(r"AWSTemplateFormatVersion|AWS::Serverless-2016-10-31", text):
        return True
    return bool(re.search(r"(?m)^\s*[\"']?Resources[\"']?\s*:", text)
                and re.search(r"[\"']?Type[\"']?\s*:\s*[\"']?AWS::", text))


def select(src, skip):
    """Pick AWS Terraform and CloudFormation, the data files Terraform loads, and licenses."""
    files = sorted(p.relative_to(src).as_posix() for p in src.rglob("*") if p.is_file())
    tf, cfn, loaded = set(), set(), set()
    for name in files:
        folders = {part.lower() for part in name.split("/")[:-1]}
        if folders & OTHER_CLOUDS or name.startswith(skip):
            continue
        if name.endswith(TERRAFORM):
            tf.add(name)
        elif is_cloudformation(src / name):
            cfn.add(name)
    known = set(files)
    for name in tf:
        for ref in LOAD_CALL.findall((src / name).read_text(errors="ignore")):
            ref = re.sub(r"\$\{path\.(module|root|cwd)\}/?", "", ref)
            target = os.path.normpath(os.path.join(os.path.dirname(name), ref))
            if target in known - tf - cfn and target.lower().endswith(LOADED):
                loaded.add(target)
    code = tf | cfn | loaded
    folders = {""}
    for name in code:
        folders.update(p.as_posix() if p.as_posix() != "." else "" for p in Path(name).parents)
    licenses = {n for n in files if LICENSE.match(os.path.basename(n)) and os.path.dirname(n) in folders}
    keep = {name: (src / name).read_bytes() for name in code | licenses}
    return keep, len(tf), len(cfn), len(files) - len(keep)


def license_texts(tree):
    """License texts, ignoring years and spacing."""
    return {name: re.sub(rb"\d{4}|\s+", b"", body) for name, body in tree.items()
            if LICENSE.match(os.path.basename(name))}


def unsafe(tree):
    found = set()
    for name, body in tree.items():
        if LICENSE.match(os.path.basename(name)):
            continue
        if b"\0" in body:
            found.add(("binary content", name))
        if len(body) > MAX_FILE:
            found.add(("very large file", name))
        text = body.decode("utf-8", "ignore")
        for kind, pattern in UNSAFE.items():
            found.update((kind, m.group(0)) for m in re.finditer(pattern, text))
    return found


def problems(old, new):
    out = []
    before, after = license_texts(old), license_texts(new)
    if any(after.get(name) != body for name, body in before.items() if "/" not in name):
        out.append("the main license changed or is gone")
    if set(after.values()) - set(before.values()):
        out.append("a new license or notice text appeared")
    out += sorted({f"new: {kind}" for kind, _ in unsafe(new) - unsafe(old)})
    if len(new) < len(old) / 2:
        out.append(f"most files are gone ({len(old)} before, {len(new)} now)")
    return out


def latest_commit(repo):
    run = subprocess.run(["git", "ls-remote", f"https://github.com/{repo}", "HEAD"], capture_output=True,
                         text=True, timeout=60, env={**os.environ, "GIT_TERMINAL_PROMPT": "0"})
    sha = run.stdout.split("\t")[0].strip()
    if run.returncode or not re.fullmatch(r"[0-9a-f]{40}", sha):
        raise RuntimeError("the upstream repo can't be reached")
    return sha


def download(repo, sha, folder):
    """Extract regular files only and return the commit date."""
    archive = folder / "src.tar.gz"
    subprocess.run(["curl", "-sSfL", "--retry", "3", "--max-time", "300", "-o", str(archive),
                    f"https://codeload.github.com/{repo}/tar.gz/{sha}"], check=True, capture_output=True)
    src, date = folder / "src", ""
    src.mkdir()
    with tarfile.open(archive) as tar:
        for member in tar:
            member.name = member.name.partition("/")[2]
            if member.isfile() and member.name:
                tar.extract(member, src, filter="data")
            date = date or datetime.fromtimestamp(member.mtime, timezone.utc).strftime("%Y-%m-%d")
    return src, date


def new_entry_problem(entry, data, named):
    missing = [k for k in ("folder", "repo", "group", "license", "license_file") if not entry.get(k)]
    if missing:
        return f"missing in sources.json: {', '.join(missing)}"
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", entry["folder"]):
        return "folder must use lowercase letters, digits and dashes"
    if sum(e.get("folder") == entry["folder"] or e.get("repo", "").lower() == entry["repo"].lower()
           for e in data["repos"]) > 1:
        return "this folder or repo is already listed"
    if entry["group"] not in data["groups"]:
        return f"group must be one of: {', '.join(data['groups'])}"
    return "" if named else "new repo, not added yet: run this script with its folder name"


def update(entry, data, named):
    """Return (status, detail) and change entry and its folder only when the update is accepted."""
    is_new = not entry.get("commit")
    if is_new and (problem := new_entry_problem(entry, data, named)):
        return "held", problem
    folder = CORPUS / entry["folder"]
    try:
        sha = latest_commit(entry["repo"])
        if sha == entry.get("commit"):
            return "unchanged", ""
        with tempfile.TemporaryDirectory() as tmp:
            src, date = download(entry["repo"], sha, Path(tmp))
            new, tf, cfn, left_out = select(src, tuple(entry.get("skip", [])))
        old = {p.relative_to(folder).as_posix(): p.read_bytes() for p in folder.rglob("*") if p.is_file()}
        flags = sorted({kind for kind, _ in unsafe(new)}) if is_new else []
        if is_new:
            reasons = [] if tf + cfn else ["no AWS Terraform or CloudFormation found"]
            if entry["license_file"] not in new:
                reasons.append(f"license file {entry['license_file']} not found")
        else:
            reasons = problems(old, new)
        if reasons:
            return "held", f"{sha[:10]}: " + "; ".join(reasons)
        shutil.rmtree(folder, ignore_errors=is_new)
        for name, body in new.items():
            path = folder / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(body)
        changed = sum(old.get(n) != new.get(n) for n in old.keys() | new.keys())
        detail = (f"added at {sha[:10]}, {len(new)} files" + (f", check: {', '.join(flags)}" if flags else "") if is_new
                  else f"{entry['commit'][:10]} to {sha[:10]}, {changed} files changed here")
        entry.update(commit=sha, date=date, terraform=tf, cloudformation=cfn, left_out=left_out)
        return "updated", detail
    except (RuntimeError, OSError, subprocess.SubprocessError, tarfile.TarError) as error:
        return "held", f"update failed: {error}"


def write_sources(data):
    lines = ["# Sources", "",
             "Every repository in `corpus/`, with the exact commit it was copied from. Files are copied unchanged.", "",
             "This page is generated from [sources.json](sources.json) by "
             "[scripts/update_corpus.py](scripts/update_corpus.py), so don't edit it by hand.", "",
             "\"Files left out\" counts everything in the upstream repo that isn't AWS Terraform, CloudFormation, "
             "a file the Terraform loads, or a license. A dash means none.", ""]
    for group in data["groups"]:
        lines += [f"## {group}", "", "| Folder | Upstream | Commit | License | Terraform files | "
                  "CloudFormation files | Files left out |", "|---|---|---|---|---:|---:|---:|"]
        for e in (e for e in data["repos"] if e.get("commit") and e["group"] == group):
            url = f"https://github.com/{e['repo']}"
            lines.append(f"| `{e['folder']}` | [{e['repo']}]({url}) | [`{e['commit'][:10]}`]({url}/tree/{e['commit']}) "
                         f"({e['date']}) | [{e['license']}](corpus/{e['folder']}/{e['license_file']}) | "
                         f"{e['terraform'] or '–'} | {e['cloudformation'] or '–'} | {e['left_out'] or '–'} |")
        lines.append("")
    (ROOT / "SOURCES.md").write_text("\n".join(lines).rstrip() + "\n")


START, END = "<!-- repo list: generated, do not edit -->", "<!-- end of repo list -->"


def write_readme(data):
    lines = [START, "| Folder | Original repo | License |", "|---|---|---|"]
    lines += [f"| [`{e['folder']}`](corpus/{e['folder']}) | [{e['repo']}](https://github.com/{e['repo']}) | "
              f"[{e['license']}](corpus/{e['folder']}/{e['license_file']}) |" for e in data["repos"] if e.get("commit")]
    lines.append("")
    readme = ROOT / "README.md"
    before, rest = readme.read_text().split(START)
    readme.write_text(before + "\n".join(lines) + END + rest.split(END)[1])


def main():
    data = json.loads((ROOT / "sources.json").read_text())
    only = set(sys.argv[1:])
    entries = [e for e in data["repos"] if not only or e.get("folder") in only]
    with ThreadPoolExecutor(4) as pool:
        results = list(pool.map(lambda e: update(e, data, e.get("folder") in only), entries))
    (ROOT / "sources.json").write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    write_sources(data)
    write_readme(data)

    report = ["## Weekly corpus update", ""]
    for status, title in (("updated", "Updated"), ("held", "Held back, needs a look"), ("unchanged", "No change")):
        rows = [f"- `{e.get('folder')}`" + (f": {d}" if d else "") for e, (s, d) in zip(entries, results) if s == status]
        report += [f"### {title} ({len(rows)})", *rows, ""]
    print("\n".join(report))
    if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        Path(summary).write_text("\n".join(report))
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a") as handle:
            handle.write(f"held={'true' if any(s == 'held' for s, _ in results) else 'false'}\n")


if __name__ == "__main__":
    main()
