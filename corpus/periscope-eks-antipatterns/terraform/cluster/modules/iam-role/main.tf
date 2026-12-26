# IAM role helper module — supports both EKS Pod Identity AND IRSA trust types.
#
# Pod Identity (trust_type = "pod-identity"):
#   - Trust principal: pods.eks.amazonaws.com
#   - Actions:         sts:AssumeRole, sts:TagSession
#   - No OIDC issuer wiring needed; just create the role.
#   - Wire the role to a (cluster, namespace, serviceAccount) with
#     aws_eks_pod_identity_association in the calling module.
#
# IRSA (trust_type = "irsa"):
#   - Trust principal: federated OIDC provider ARN (var.oidc_provider_arn)
#   - Action:          sts:AssumeRoleWithWebIdentity
#   - Condition:       StringEquals on <issuer>:sub = system:serviceaccount:<ns>:<sa>
#   - SA then needs an annotation: eks.amazonaws.com/role-arn=<this-role-arn>
#
# trust_override_json escape hatch:
#   For antipatterns that need a non-standard trust policy (e.g. #12 broad
#   StringLike trust), pass a fully-formed assume-role-policy JSON string
#   and the module emits it verbatim. trust_type is then ignored.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.28"
    }
  }
}

locals {
  # OIDC issuer hostname for IRSA trust conditions: drop the leading https://.
  # When trust_type != "irsa", oidc_issuer_url is null — guard with a coalesce
  # so the string template inside the IRSA branch below doesn't trip on null
  # even though that branch isn't selected.
  oidc_issuer_host = coalesce(replace(coalesce(var.oidc_issuer_url, "https://_unused"), "https://", ""), "_unused")

  pod_identity_trust = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })

  # IRSA trust is inlined into the trust_policy ternary below (rather than
  # defined as its own local) so terraform evaluates it lazily — only when
  # trust_type == "irsa". A top-level `irsa_trust = jsonencode(...)` local
  # would be evaluated eagerly and fail with "null template interpolation"
  # for every pod-identity-only caller.
  trust_policy = (
    var.trust_override_json != null ? var.trust_override_json :
    var.trust_type == "pod-identity" ? local.pod_identity_trust :
    var.trust_type == "irsa" ? jsonencode({
      Version = "2012-10-17"
      Statement = [{
        Effect    = "Allow"
        Principal = { Federated = var.oidc_provider_arn }
        Action    = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${local.oidc_issuer_host}:sub" = "system:serviceaccount:${coalesce(var.namespace, "_unused")}:${coalesce(var.service_account, "_unused")}"
            "${local.oidc_issuer_host}:aud" = "sts.amazonaws.com"
          }
        }
      }]
    }) :
    null # invalid; resource precondition catches this with a clear error
  )
}

resource "aws_iam_role" "this" {
  name = var.name

  assume_role_policy = local.trust_policy

  tags = var.tags

  lifecycle {
    precondition {
      condition     = local.trust_policy != null
      error_message = "trust_type must be 'pod-identity' or 'irsa', or trust_override_json must be set."
    }
    precondition {
      condition     = var.trust_type != "irsa" || (var.oidc_provider_arn != null && var.oidc_issuer_url != null && var.namespace != null && var.service_account != null)
      error_message = "IRSA trust requires oidc_provider_arn, oidc_issuer_url, namespace, and service_account."
    }
  }
}

# Inline policy (the antipattern content) — one per role.
resource "aws_iam_role_policy" "inline" {
  count = var.inline_policy_json != null ? 1 : 0

  name   = "${var.name}-inline"
  role   = aws_iam_role.this.name
  policy = var.inline_policy_json
}

# Managed policy attachments (for clean control roles that use AWS-managed policies).
resource "aws_iam_role_policy_attachment" "managed" {
  for_each = toset(var.managed_policy_arns)

  role       = aws_iam_role.this.name
  policy_arn = each.value
}
