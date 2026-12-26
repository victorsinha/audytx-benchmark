output "periscope_role_arn" {
  description = "IAM role assumed by the Periscope server SA via Pod Identity. Pass to helm via --set podIdentity.roleArn=..."
  value       = aws_iam_role.periscope.arn
}

output "periscope_role_name" {
  description = "Name of the Periscope server IAM role (without ARN prefix)."
  value       = aws_iam_role.periscope.name
}

output "periscope_ecr_repo_uri" {
  description = "ECR Private repo URI for the periscope-server image. Push target for the demo capture session's local docker build."
  value       = aws_ecr_repository.periscope.repository_url
}

output "cluster_name" {
  value = var.cluster_name
}

output "region" {
  value = var.region
}

output "account_id" {
  value = local.account_id
}
