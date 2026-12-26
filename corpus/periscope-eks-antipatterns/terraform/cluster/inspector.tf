# Inspector v2 — account-level enable for ECR + EC2 finding types.
#
# Inspector v2 scans account-wide, not per-cluster. Once enabled:
#   - every ECR push triggers an image scan
#   - every EC2 instance with the Inspector SSM agent gets scanned
#
# Periscope's CVE backend (internal/cve/manager.go) pulls findings from
# inspector2:ListFindings and joins them to Pod.status.containerStatuses[].imageID
# (ECR) and Node.providerID (EC2).
#
# Cost (May 2026): ~$0.097 per ECR image scan/month + $1.51 per EC2
# instance/month (US regions). Free tier: 100 ECR scans + 25 EC2
# instances/account for 15 days. A capture session lives well inside.
#
# ⚠️ Account-wide effect: `terraform destroy` disables Inspector v2 for
# the ENTIRE account, not just this cluster. If the account is shared
# with other workloads using Inspector v2, comment out aws_inspector2_enabler
# before `terraform destroy` — or set auto_enable.ec2/ecr = false
# selectively so other consumers keep working.

resource "aws_inspector2_enabler" "this" {
  account_ids    = [data.aws_caller_identity.current.account_id]
  resource_types = ["ECR", "EC2"]
}
