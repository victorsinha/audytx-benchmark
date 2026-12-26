# Pod Identity associations — 5 clean cases.
#
# The two orphan cases (#8 legacy-importer, #9 metrics-collector) are
# created in 03-orphan-bootstrap.sh and not visible to terraform.

# ── #6 — orders-api (PI only) ──────────────────────────────────────────
resource "aws_eks_pod_identity_association" "orders_api" {
  cluster_name    = var.cluster_name
  namespace       = "prod"
  service_account = "orders-api"
  role_arn        = module.orders_api_role.role_arn
  tags            = var.tags
}

# ── #10b — payments-worker (PI half of dual-source) ────────────────────
# Same SA also gets an IRSA annotation in 06-service-accounts.yaml. The
# dual-source warning fires because BOTH bindings are present.
resource "aws_eks_pod_identity_association" "payments_worker" {
  cluster_name    = var.cluster_name
  namespace       = "prod"
  service_account = "payments-worker"
  role_arn        = module.payments_pi_role.role_arn
  tags            = var.tags
}

# ── inventory-svc (clean control — same role both ways) ───────────────
# Same SA also gets an IRSA annotation pointing at this same role. The
# trust policy on inventory_svc_role allows BOTH principals.
resource "aws_eks_pod_identity_association" "inventory_svc" {
  cluster_name    = var.cluster_name
  namespace       = "prod"
  service_account = "inventory-svc"
  role_arn        = module.inventory_svc_role.role_arn
  tags            = var.tags
}

# ── Clean control — team-data/data-team-runner ────────────────────────
resource "aws_eks_pod_identity_association" "data_team_runner" {
  cluster_name    = var.cluster_name
  namespace       = "team-data"
  service_account = "data-team-runner"
  role_arn        = module.data_team_runner_role.role_arn
  tags            = var.tags
}

# ── #11 — team-data/default (the namespace blind spot) ────────────────
# Pods in team-data that omit serviceAccountName: inherit these
# permissions silently.
resource "aws_eks_pod_identity_association" "team_data_default" {
  cluster_name    = var.cluster_name
  namespace       = "team-data"
  service_account = "default"
  role_arn        = module.team_data_broad_role.role_arn
  tags            = var.tags
}
