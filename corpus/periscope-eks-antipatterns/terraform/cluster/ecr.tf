# ECR Private repos for the security fixture.
#
# Inspector v2 only scans ECR images (not Docker Hub, not ECR Public).
# To get CVE chips lighting up on the v1.1 Security tab, the four
# intentionally-vulnerable images live in ECR Private here.
#
# Seeding flow:
#   1. `terraform apply` creates these repos.
#   2. Operator runs terraform/fixtures/security/docker-pull-push.sh
#      which pulls the four upstream images and pushes them to these
#      repos. Inspector v2 auto-scans on push.
#   3. terraform/fixtures/security/workloads.yaml deploys workloads
#      pulling from these ECR URIs.
#
# Lifecycle: keep last 5 images per repo (room for ~5 capture cycles
# before the oldest gets pruned automatically).

locals {
  vuln_repos = {
    nginx   = "Old nginx (1.16-alpine) — HIGH-severity CVEs for the 'legacy web tier' story."
    grafana = "Old Grafana (7.5.0) — HIGH CVEs in older releases, exercises Deployment-level chip aggregate."
    redis   = "Old Redis (5.0.7-alpine) — MED/HIGH mix, exercises StatefulSet detail pane."
    busybox = "Old busybox (1.27) — LOW + MED mix, severity-chip variety."
  }
}

resource "aws_ecr_repository" "vuln" {
  for_each = local.vuln_repos

  name                 = "${local.cluster_name}/${each.key}"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  # ECR tag values are restricted to [A-Za-z0-9 _.:/=+-@] — stricter than
  # most AWS services. Do NOT add a Description tag with em-dashes / smart
  # quotes / unicode; per-repo descriptions live in the local.vuln_repos
  # comments above instead.
  tags = merge(local.tags, {
    Purpose = "cve-fixture"
  })
}

resource "aws_ecr_lifecycle_policy" "vuln" {
  for_each = aws_ecr_repository.vuln

  repository = each.value.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep last 5 images, expire older."
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 5
      }
      action = { type = "expire" }
    }]
  })
}
