# Role ARNs — consumed by:
#   - 06-service-accounts.yaml's IRSA annotations (kubectl envsubst flow)
#   - 03-orphan-bootstrap.sh for verification round-trips
#
# To inject ARNs into the SA YAMLs, the bootstrap.sh wrapper does:
#   terraform output -json role_arns | jq ... > rendered-sa.yaml
# (See 06-service-accounts.yaml's header comment for the exact envsubst recipe.)

output "role_arns" {
  description = "Map of antipattern role name → ARN. Used to render SA annotations and Access Entry shell scripts."
  value = {
    checkout                 = module.checkout_role.role_arn
    orders_api               = module.orders_api_role.role_arn
    payments_irsa            = module.payments_irsa_role.role_arn
    payments_pi              = module.payments_pi_role.role_arn
    inventory_svc            = module.inventory_svc_role.role_arn
    notifications_dispatcher = module.notifications_dispatcher_role.role_arn
    audit_relay              = module.audit_relay_role.role_arn
    cron_rotator             = module.cron_rotator_role.role_arn
    data_team_runner         = module.data_team_runner_role.role_arn
    team_data_broad          = module.team_data_broad_role.role_arn
  }
}

output "oidc_issuer_host" {
  description = "OIDC issuer hostname (for IRSA trust-condition lookups during verification)."
  value       = local.oidc_issuer_host
}

output "account_id" {
  description = "AWS account ID — used by shell scripts to build ARNs."
  value       = local.account_id
}

output "cluster_name" {
  description = "Cluster name — passed through for shell scripts."
  value       = var.cluster_name
}

output "region" {
  description = "AWS region — passed through for shell scripts."
  value       = var.region
}
