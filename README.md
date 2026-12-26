<a href="https://audytx.com">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.png">
    <img src="assets/banner-light.png" alt="audytx">
  </picture>
</a>

# audytx-benchmark

[![Weekly refresh](https://github.com/victorsinha/audytx-benchmark/actions/workflows/update-corpus.yml/badge.svg)](https://github.com/victorsinha/audytx-benchmark/actions/workflows/update-corpus.yml)
[![License: varies by folder](https://img.shields.io/badge/license-varies_by_folder-6a6558)](#license)
[![audytx.com](https://img.shields.io/badge/audytx.com-9e3b2e)](https://audytx.com)

A curated collection of 35 open-source AWS Terraform and CloudFormation repositories for testing IaC security scanners. Refreshed weekly.

**Warning:** This corpus contains intentionally vulnerable infrastructure code. Do not deploy it.

## audytx results

| Issues caught | Median scan time | Scanned |
|:---:|:---:|:---:|
| **4,936 of 7,757** | **99 ms** | **December 26, 2026** |
| 31 graded repositories | per repository | [`scan-2026-12-26`](https://github.com/victorsinha/audytx-benchmark/tree/scan-2026-12-26) |

audytx 1.19.760 (build `58c813d`)

**Terraform**

| Repository | Total possible issues (approx) | Issues caught | Caught % | False positives | Scan time |
|---|---:|---:|---:|---:|---:|
| [`terragoat`](corpus/terragoat) | 132 | 83 | 63% | 0 | 35&nbsp;ms |
| [`sadcloud`](corpus/sadcloud) | 161 | 30 | 19% | 8 | 106&nbsp;ms |
| [`iam-vulnerable`](corpus/iam-vulnerable) | 185 | 169 | 91% | 57 | 174&nbsp;ms |
| [`cloudfoxable`](corpus/cloudfoxable) | 325 | 211 | 65% | 15 | 318&nbsp;ms |
| [`cloudgoat`](corpus/cloudgoat) | 666 | 483 | 73% | 53 | 535&nbsp;ms |
| [`awsgoat`](corpus/awsgoat) | 162 | 110 | 68% | 2 | 79&nbsp;ms |
| [`terraformgoat`](corpus/terraformgoat) | 148 | 115 | 78% | 0 | 54&nbsp;ms |
| [`pathfinding-labs`](corpus/pathfinding-labs) | 1,410 | 949 | 67% | 109 | 4,087&nbsp;ms |
| [`stratus-red-team`](corpus/stratus-red-team) | 169 | 123 | 73% | 2 | 73&nbsp;ms |
| [`hazprone`](corpus/hazprone) | 70 | 48 | 69% | 0 | 27&nbsp;ms |
| [`terrafail`](corpus/terrafail) | 260 | 172 | 66% | 20 | 112&nbsp;ms |
| [`gnawlab`](corpus/gnawlab) | 10 | 1 | 10% | 0 | 286&nbsp;ms |
| [`aws-security-agent-demo`](corpus/aws-security-agent-demo) | 61 | 39 | 64% | 0 | 29&nbsp;ms |
| [`periscope-eks-antipatterns`](corpus/periscope-eks-antipatterns) | 13 | 8 | 62% | 1 | 38&nbsp;ms |
| [`cloud-security-before-after`](corpus/cloud-security-before-after) | 58 | 44 | 76% | 4 | 31&nbsp;ms |
| [`aws-vulnerable-to-secure-architecture`](corpus/aws-vulnerable-to-secure-architecture) | 85 | 54 | 64% | 3 | 48&nbsp;ms |
| [`aws-security-best-practices`](corpus/aws-security-best-practices) | 40 | 29 | 73% | 3 | 52&nbsp;ms |
| [`regresso`](corpus/regresso) | 85 | 58 | 68% | 54 | 347&nbsp;ms |
| [`agent-inject`](corpus/agent-inject) | 52 | 31 | 60% | 6 | 76&nbsp;ms |
| [`terraform-aws-secure-baseline`](corpus/terraform-aws-secure-baseline) | 33 | 19 | 58% | 11 | 1,244&nbsp;ms |
| [`terraform-aws-vpc`](corpus/terraform-aws-vpc) | 26 | 10 | 38% | 3 | 2,845&nbsp;ms |
| [`ecs-fullstack-app`](corpus/ecs-fullstack-app) | 46 | 27 | 59% | 0 | 107&nbsp;ms |

**CloudFormation**

| Repository | Total possible issues (approx) | Issues caught | Caught % | False positives | Scan time |
|---|---:|---:|---:|---:|---:|
| [`kaimonkey`](corpus/kaimonkey) | 150 | 104 | 69% | 4 | 166&nbsp;ms |
| [`terrabuck`](corpus/terrabuck) | 1,153 | 791 | 69% | 24 | 499&nbsp;ms |
| [`aws-sample-vulnerable-app`](corpus/aws-sample-vulnerable-app) | 24 | 16 | 67% | 1 | 20&nbsp;ms |
| [`dvsa`](corpus/dvsa) | 153 | 91 | 59% | 20 | 99&nbsp;ms |
| [`serverless-goat`](corpus/serverless-goat) | 20 | 15 | 75% | 0 | 19&nbsp;ms |
| [`fortify-iac-samples`](corpus/fortify-iac-samples) | 24 | 16 | 67% | 0 | 30&nbsp;ms |
| [`hpinfrastructure`](corpus/hpinfrastructure) | 8 | 4 | 50% | 4 | 20&nbsp;ms |
| [`aws-cloudformation-templates`](corpus/aws-cloudformation-templates) | 1,892 | 1,010 | 53% | 82 | 3,780&nbsp;ms |
| [`widdix-cf-templates`](corpus/widdix-cf-templates) | 136 | 76 | 56% | 28 | 2,127&nbsp;ms |

> **Want to check your own code?** Try audytx in the [playground](https://audytx.com/playground), install the [GitHub App](https://github.com/apps/audytx), or connect your coding agent through the [MCP server](https://audytx.com/docs/mcp).

### How it was graded

- **Total possible issues (approx):** problems recorded in our own labels. AI models wrote them, using a checklist based on AWS and Terraform documentation. Up to 3% may be wrong.
- **False positives:** audytx findings that the labels say are not a problem. Findings without a clear label are not counted.
- **Not graded yet:** `cfn-nag-examples`, `cloud-defense-lab`, `insecurity-inc` and `wrongsecrets` have no labels.

**Testing rig:** Intel Core i5-13500 (14 cores, 20 threads), 64 GB RAM, NVMe SSD, Ubuntu 26.04.1 LTS.

## Quick start

```bash
git clone https://github.com/victorsinha/audytx-benchmark.git && cd audytx-benchmark
git checkout scan-2026-12-26   # the version scanned above
```

Run your scanner on each folder in `corpus/`.

## Repositories

Only part of each repository is copied. The files are unchanged. Commits are listed in [SOURCES.md](SOURCES.md).

<!-- repo list: generated, do not edit -->
| Folder | Original repo | License |
|---|---|---|
| [`terragoat`](corpus/terragoat) | [bridgecrewio/terragoat](https://github.com/bridgecrewio/terragoat) | [Apache-2.0](corpus/terragoat/LICENSE) |
| [`sadcloud`](corpus/sadcloud) | [nccgroup/sadcloud](https://github.com/nccgroup/sadcloud) | [AGPL-3.0](corpus/sadcloud/LICENSE) |
| [`kaimonkey`](corpus/kaimonkey) | [tenable/KaiMonkey](https://github.com/tenable/KaiMonkey) | [Apache-2.0](corpus/kaimonkey/LICENSE) |
| [`iam-vulnerable`](corpus/iam-vulnerable) | [BishopFox/iam-vulnerable](https://github.com/BishopFox/iam-vulnerable) | [MIT](corpus/iam-vulnerable/LICENSE) |
| [`cloudfoxable`](corpus/cloudfoxable) | [BishopFox/cloudfoxable](https://github.com/BishopFox/cloudfoxable) | [MIT](corpus/cloudfoxable/LICENSE) |
| [`cloudgoat`](corpus/cloudgoat) | [RhinoSecurityLabs/cloudgoat](https://github.com/RhinoSecurityLabs/cloudgoat) | [BSD-3-Clause](corpus/cloudgoat/LICENSE) |
| [`awsgoat`](corpus/awsgoat) | [ine-labs/AWSGoat](https://github.com/ine-labs/AWSGoat) | [MIT](corpus/awsgoat/LICENSE) |
| [`terraformgoat`](corpus/terraformgoat) | [HXSecurity/TerraformGoat](https://github.com/HXSecurity/TerraformGoat) | [Apache-2.0](corpus/terraformgoat/LICENSE) |
| [`pathfinding-labs`](corpus/pathfinding-labs) | [DataDog/pathfinding-labs](https://github.com/DataDog/pathfinding-labs) | [Apache-2.0](corpus/pathfinding-labs/LICENSE) |
| [`stratus-red-team`](corpus/stratus-red-team) | [DataDog/stratus-red-team](https://github.com/DataDog/stratus-red-team) | [Apache-2.0](corpus/stratus-red-team/LICENSE) |
| [`hazprone`](corpus/hazprone) | [stafordtituss/HazProne](https://github.com/stafordtituss/HazProne) | [BSD-3-Clause](corpus/hazprone/LICENSE) |
| [`terrafail`](corpus/terrafail) | [drata-compliance-as-code/terrafail](https://github.com/drata-compliance-as-code/terrafail) | [Apache-2.0](corpus/terrafail/LICENSE) |
| [`terrabuck`](corpus/terrabuck) | [SymbioticSec/terrabuck](https://github.com/SymbioticSec/terrabuck) | [MIT](corpus/terrabuck/LICENSE) |
| [`gnawlab`](corpus/gnawlab) | [beaver-dam-community/gnawlab](https://github.com/beaver-dam-community/gnawlab) | [Apache-2.0](corpus/gnawlab/LICENSE) |
| [`aws-security-agent-demo`](corpus/aws-security-agent-demo) | [aws-samples/sample-security-agent-demo](https://github.com/aws-samples/sample-security-agent-demo) | [MIT-0](corpus/aws-security-agent-demo/LICENSE) |
| [`wrongsecrets`](corpus/wrongsecrets) | [OWASP/wrongsecrets](https://github.com/OWASP/wrongsecrets) | [AGPL-3.0](corpus/wrongsecrets/LICENSE) |
| [`periscope-eks-antipatterns`](corpus/periscope-eks-antipatterns) | [gnana997/periscope-demo-eks-antipatterns](https://github.com/gnana997/periscope-demo-eks-antipatterns) | [Apache-2.0](corpus/periscope-eks-antipatterns/LICENSE) |
| [`cfn-nag-examples`](corpus/cfn-nag-examples) | [stelligent/cfn_nag_examples](https://github.com/stelligent/cfn_nag_examples) | [MIT](corpus/cfn-nag-examples/LICENSE.md) |
| [`aws-sample-vulnerable-app`](corpus/aws-sample-vulnerable-app) | [aws-samples/sample-vulnerable-app-for-security-and-devops-agents](https://github.com/aws-samples/sample-vulnerable-app-for-security-and-devops-agents) | [MIT-0](corpus/aws-sample-vulnerable-app/LICENSE) |
| [`dvsa`](corpus/dvsa) | [OWASP/DVSA](https://github.com/OWASP/DVSA) | [GPL-3.0](corpus/dvsa/LICENSE) |
| [`serverless-goat`](corpus/serverless-goat) | [OWASP/serverless-goat](https://github.com/OWASP/serverless-goat) | [AGPL-3.0](corpus/serverless-goat/LICENSE) |
| [`fortify-iac-samples`](corpus/fortify-iac-samples) | [fortify-presales/iac-samples](https://github.com/fortify-presales/iac-samples) | [MIT](corpus/fortify-iac-samples/LICENSE) |
| [`hpinfrastructure`](corpus/hpinfrastructure) | [dacman28/hpinfrastructure](https://github.com/dacman28/hpinfrastructure) | [MIT](corpus/hpinfrastructure/LICENSE) |
| [`cloud-security-before-after`](corpus/cloud-security-before-after) | [t4lh8/cloud-security-before-after](https://github.com/t4lh8/cloud-security-before-after) | [MIT](corpus/cloud-security-before-after/LICENSE) |
| [`aws-vulnerable-to-secure-architecture`](corpus/aws-vulnerable-to-secure-architecture) | [vallabh-13/aws-vulnerable-to-secure-architecture](https://github.com/vallabh-13/aws-vulnerable-to-secure-architecture) | [Apache-2.0](corpus/aws-vulnerable-to-secure-architecture/LICENSE) |
| [`cloud-defense-lab`](corpus/cloud-defense-lab) | [NirvikAILabs/cloud-defense-lab](https://github.com/NirvikAILabs/cloud-defense-lab) | [MIT](corpus/cloud-defense-lab/LICENSE) |
| [`aws-security-best-practices`](corpus/aws-security-best-practices) | [sharanch/aws-security-best-practices](https://github.com/sharanch/aws-security-best-practices) | [MIT](corpus/aws-security-best-practices/LICENSE) |
| [`regresso`](corpus/regresso) | [gabrielpav/regresso](https://github.com/gabrielpav/regresso) | [MIT](corpus/regresso/LICENSE) |
| [`agent-inject`](corpus/agent-inject) | [keirendev/agent-inject](https://github.com/keirendev/agent-inject) | [Apache-2.0](corpus/agent-inject/LICENSE) |
| [`aws-cloudformation-templates`](corpus/aws-cloudformation-templates) | [aws-cloudformation/aws-cloudformation-templates](https://github.com/aws-cloudformation/aws-cloudformation-templates) | [Apache-2.0](corpus/aws-cloudformation-templates/LICENSE.txt) |
| [`terraform-aws-secure-baseline`](corpus/terraform-aws-secure-baseline) | [nozaq/terraform-aws-secure-baseline](https://github.com/nozaq/terraform-aws-secure-baseline) | [MIT](corpus/terraform-aws-secure-baseline/LICENSE) |
| [`insecurity-inc`](corpus/insecurity-inc) | [smartao/insecurity-inc](https://github.com/smartao/insecurity-inc) | [Apache-2.0](corpus/insecurity-inc/LICENSE) |
| [`widdix-cf-templates`](corpus/widdix-cf-templates) | [widdix/aws-cf-templates](https://github.com/widdix/aws-cf-templates) | [Apache-2.0](corpus/widdix-cf-templates/LICENSE) |
| [`terraform-aws-vpc`](corpus/terraform-aws-vpc) | [terraform-aws-modules/terraform-aws-vpc](https://github.com/terraform-aws-modules/terraform-aws-vpc) | [Apache-2.0](corpus/terraform-aws-vpc/LICENSE) |
| [`ecs-fullstack-app`](corpus/ecs-fullstack-app) | [aws-samples/amazon-ecs-fullstack-app-terraform](https://github.com/aws-samples/amazon-ecs-fullstack-app-terraform) | [MIT-0](corpus/ecs-fullstack-app/LICENSE) |
<!-- end of repo list -->

## Contributing

Contributions are welcome. To add a repository with AWS Terraform or CloudFormation and an open-source license:

1. Add it to [sources.json](sources.json) with `folder`, `repo`, `group`, `license` and `license_file`.
2. Run `python3 scripts/update_corpus.py <folder>` (Python 3.12 or later). It copies the files and fills in the rest.
3. Open a pull request with all the changes.

To change the code of a repository listed here, contribute to the original repository, not this one. The weekly refresh copies the code from there.

**Thank you:** Get [audytx Plus](https://audytx.com/pricing) ($20/month) free for one month for every month you add a repository. [Reach out to us](https://audytx.com/contact) after your PR is merged to claim it.

## License

Each folder in `corpus/` keeps its original license. Everything else is under [Apache-2.0](LICENSE).
