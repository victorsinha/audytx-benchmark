# ── 10 IAM roles + inline policies for the 12 antipatterns ────────────
#
# Each role is created via the cluster/modules/iam-role helper. The trust
# type (Pod Identity vs IRSA) is set per-role; a couple of cases use
# trust_override_json for non-standard trust (#10 same-role dual-bind, #12
# broad OIDC trust).
#
# Two more antipattern roles (#8 orphan PI, #9 orphan IRSA) are NOT here —
# they're created in 03-orphan-bootstrap.sh, wired to SAs, then deleted
# (terraform can't model "create then delete" cleanly in one apply).
#
# Naming: every role prefixed with the cluster name to reduce collision
# risk if any of these IAM JSONs get accidentally applied elsewhere.

# ── #3 — Action "s3:*" wildcard on a specific bucket ──────────────────
# Looks scoped (specific bucket), is actually destructive (DeleteBucket, etc.
# allowed). Surfaces in Periscope as a red 'wildcard' chip on the action.
module "checkout_role" {
  source = "../../cluster/modules/iam-role"

  name              = "${local.role_prefix}checkout-role"
  trust_type        = "irsa"
  oidc_provider_arn = local.oidc_provider_arn
  oidc_issuer_url   = local.oidc_issuer_url
  namespace         = "prod"
  service_account   = "checkout"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "Antipattern3S3WildcardAction"
      Effect   = "Allow"
      Action   = "s3:*"
      Resource = "arn:aws:s3:::${var.cluster_name}-orders-protected/*"
    }]
  })

  tags = var.tags
}

# ── #6 — Narrow action, wildcard resource ARN (corrected) ─────────────
# s3:GetObject is object-level; the resource needs the trailing /* to
# match anything. Original spec wrote arn:aws:s3:::* which grants nothing.
# Surfaces as a single Allow row in the AWS Access tab — no sensitive chip
# on s3:GetObject itself; the antipattern is the over-broad RESOURCE.
module "orders_api_role" {
  source = "../../cluster/modules/iam-role"

  name       = "${local.role_prefix}orders-api-role"
  trust_type = "pod-identity"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "Antipattern6NarrowActionWildcardResource"
      Effect   = "Allow"
      Action   = "s3:GetObject"
      Resource = "arn:aws:s3:::*/*"
    }]
  })

  tags = var.tags
}

# ── #10a — IRSA half of the dual-source case (scoped, "what you think you have") ──
module "payments_irsa_role" {
  source = "../../cluster/modules/iam-role"

  name              = "${local.role_prefix}payments-irsa-role"
  trust_type        = "irsa"
  oidc_provider_arn = local.oidc_provider_arn
  oidc_issuer_url   = local.oidc_issuer_url
  namespace         = "prod"
  service_account   = "payments-worker"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "Antipattern10aNarrowIRSA"
      Effect   = "Allow"
      Action   = "s3:GetObject"
      Resource = "arn:aws:s3:::${var.cluster_name}-payments-prod/*"
    }]
  })

  tags = var.tags
}

# ── #10b — Pod Identity half (broad, "what you actually have at runtime") ──
# Pod Identity wins over IRSA when both are bound; this role is the one
# whose permissions actually take effect. The dual-source warning in
# Periscope flags this exact configuration.
module "payments_pi_role" {
  source = "../../cluster/modules/iam-role"

  name       = "${local.role_prefix}payments-pi-role"
  trust_type = "pod-identity"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "Antipattern10bBroadPodIdentity"
      Effect   = "Allow"
      Action   = "s3:*"
      Resource = "*"
    }]
  })

  tags = var.tags
}

# ── Clean control: dual-source-same-role ──────────────────────────────
# inventory-svc gets BOTH IRSA annotation AND Pod Identity association,
# both pointing at this single role. Surfaces as dual-source in Periscope
# but renders cleanly because the bindings agree on permissions.
# Requires a combined trust policy (Pod Identity service principal AND
# OIDC federated principal in the same role).
module "inventory_svc_role" {
  source = "../../cluster/modules/iam-role"

  name = "${local.role_prefix}inventory-svc-role"

  trust_override_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PodIdentityHalf"
        Effect    = "Allow"
        Principal = { Service = "pods.eks.amazonaws.com" }
        Action    = ["sts:AssumeRole", "sts:TagSession"]
      },
      {
        Sid       = "IRSAHalf"
        Effect    = "Allow"
        Principal = { Federated = local.oidc_provider_arn }
        Action    = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${local.oidc_issuer_host}:sub" = "system:serviceaccount:prod:inventory-svc"
            "${local.oidc_issuer_host}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "InventoryReadOnly"
      Effect   = "Allow"
      Action   = "s3:GetObject"
      Resource = "arn:aws:s3:::${var.cluster_name}-inventory/*"
    }]
  })

  tags = var.tags
}

# ── #12 — Broad OIDC trust policy (StringLike wildcard subject) ───────
# v1.1 SPA renders nothing special for this — trust-policy validation is
# v1.2. Bake it into the cluster anyway so screenshots are ready when v1.2
# ships. For v1.1 the role works as IRSA; the broad-trust footgun is
# invisible until v1.2's chip lands.
#
# Original spec used StringEquals (doesn't honor wildcards in values) and
# wildcarded the issuer URL (issuer is cluster-specific). Corrected here:
# StringLike, spelled-out issuer.
module "notifications_dispatcher_role" {
  source = "../../cluster/modules/iam-role"

  name = "${local.role_prefix}notifications-dispatcher-role"

  trust_override_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "Antipattern12BroadTrust"
      Effect    = "Allow"
      Principal = { Federated = local.oidc_provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringLike = {
          "${local.oidc_issuer_host}:sub" = "system:serviceaccount:default:*"
        }
      }
    }]
  })

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "BenignSQSList"
      Effect   = "Allow"
      Action   = "sqs:ListQueues"
      Resource = "*"
    }]
  })

  tags = var.tags
}

# ── #7 — secretsmanager:GetSecretValue on wildcard resource ────────────
# "This single pod can read every secret in the account." Among the most
# demoable rows for the launch blog. Sensitive-perms catalog flags this
# action regardless of context.
module "audit_relay_role" {
  source = "../../cluster/modules/iam-role"

  name              = "${local.role_prefix}audit-relay-role"
  trust_type        = "irsa"
  oidc_provider_arn = local.oidc_provider_arn
  oidc_issuer_url   = local.oidc_issuer_url
  namespace         = "staging"
  service_account   = "audit-relay"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "Antipattern7SecretsManagerWildcard"
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = "*"
    }]
  })

  tags = var.tags
}

# ── #1 + #2 + #4 + #5 — cron-rotator stacking ─────────────────────────
# The "worst role in the cluster" — 4 sensitive antipatterns stacked
# behind 2 benign statements (so a casual reviewer skims past). Used by
# the reverse-lookup demo as the row that fires for every dangerous-action
# query.
module "cron_rotator_role" {
  source = "../../cluster/modules/iam-role"

  name              = "${local.role_prefix}cron-rotator-role"
  trust_type        = "irsa"
  oidc_provider_arn = local.oidc_provider_arn
  oidc_issuer_url   = local.oidc_issuer_url
  namespace         = "staging"
  service_account   = "cron-rotator"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # Benign #1 — looks like a normal cron logging permission.
      {
        Sid      = "BenignLogStream"
        Effect   = "Allow"
        Action   = "logs:CreateLogStream"
        Resource = "arn:aws:logs:*:*:log-group:/${var.cluster_name}/cron-rotator:*"
      },
      # Benign #2 — looks like normal metric reporting, scoped to a namespace.
      {
        Sid      = "BenignMetrics"
        Effect   = "Allow"
        Action   = "cloudwatch:PutMetricData"
        Resource = "*"
        Condition = {
          StringEquals = {
            "cloudwatch:namespace" = "${var.cluster_name}/cron"
          }
        }
      },
      # #1 — Action: "*" on Resource: "*" (full admin in disguise)
      {
        Sid      = "Antipattern1FullAdmin"
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      },
      # #2 — iam:* wildcard
      {
        Sid      = "Antipattern2IAMWildcard"
        Effect   = "Allow"
        Action   = "iam:*"
        Resource = "*"
      },
      # #4 — iam:PassRole on Resource: "*"
      {
        Sid      = "Antipattern4PassRoleWildcard"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = "*"
      },
      # #5 — sts:AssumeRole on Resource: "*"
      {
        Sid      = "Antipattern5AssumeRoleWildcard"
        Effect   = "Allow"
        Action   = "sts:AssumeRole"
        Resource = "*"
      },
    ]
  })

  tags = var.tags
}

# ── Clean control — team-data/analytics-runner ─────────────────────────
module "data_team_runner_role" {
  source = "../../cluster/modules/iam-role"

  name       = "${local.role_prefix}data-team-runner-role"
  trust_type = "pod-identity"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "AnalyticsReadOnly"
      Effect   = "Allow"
      Action   = "s3:GetObject"
      Resource = "arn:aws:s3:::${var.cluster_name}-analytics/*"
    }]
  })

  tags = var.tags
}

# ── #11 — Default-SA blind spot ───────────────────────────────────────
# Pod Identity association binds the team-data namespace's DEFAULT SA to
# this broad role. Workloads in team-data that DON'T specify a
# serviceAccountName silently inherit these permissions.
# v1.1: visible by inspection on the PodIdentitySection.
# v1.2: surfaces a namespace-level warning chip.
module "team_data_broad_role" {
  source = "../../cluster/modules/iam-role"

  name       = "${local.role_prefix}team-data-broad-role"
  trust_type = "pod-identity"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "Antipattern11BroadDefaultSA"
      Effect = "Allow"
      Action = [
        "s3:*",
        "secretsmanager:GetSecretValue",
      ]
      Resource = "*"
    }]
  })

  tags = var.tags
}

# ── Pattern coverage ───────────────────────────────────────────────────
# Antipatterns wired here (TF):
#   #1  cron_rotator_role — Action: "*" Resource: "*"
#   #2  cron_rotator_role — iam:*
#   #3  checkout_role     — s3:* wildcard action
#   #4  cron_rotator_role — iam:PassRole on Resource: "*"
#   #5  cron_rotator_role — sts:AssumeRole on Resource: "*"
#   #6  orders_api_role   — narrow action + wildcard resource ARN
#   #7  audit_relay_role  — secretsmanager:GetSecretValue *
#   #10 payments_*_role   — dual-source different roles
#   #11 team_data_broad   — default-SA inherits broad role
#   #12 notifications_…   — broad OIDC trust policy
#
# Antipatterns wired in 03-orphan-bootstrap.sh (TF can't model "create then delete"):
#   #8  legacy-importer-role  — orphan Pod Identity association
#   #9  metrics-collector-role — stale IRSA annotation
