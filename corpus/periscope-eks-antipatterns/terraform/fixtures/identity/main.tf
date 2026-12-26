# Identity fixtures — 12 IAM antipatterns wired into the periscope-demo cluster.
#
# This terraform root reads the cluster's identity from the AWS API (not via
# remote state) — that means: apply terraform/cluster/ first, confirm
# `aws eks describe-cluster --name periscope-demo` works, THEN run this.
#
# The "Pattern coverage" comment block at the bottom of 01-iam-roles.tf
# maps each antipattern (#1–#12) to its TF resource or shell script.

provider "aws" {
  region = var.region
}

# ── Cluster identity ─────────────────────────────────────────────────────
# Pulls cluster info we need without coupling to the cluster module's
# state file (operator can apply cluster + fixtures in separate workdirs).

data "aws_eks_cluster" "demo" {
  name = var.cluster_name
}

data "aws_caller_identity" "current" {}

locals {
  account_id       = data.aws_caller_identity.current.account_id
  oidc_issuer_url  = data.aws_eks_cluster.demo.identity[0].oidc[0].issuer
  oidc_issuer_host = replace(local.oidc_issuer_url, "https://", "")
  oidc_provider_arn = "arn:aws:iam::${local.account_id}:oidc-provider/${local.oidc_issuer_host}"

  role_prefix = "${var.cluster_name}-"
}
