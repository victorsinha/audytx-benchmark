output "cluster_name" {
  description = "EKS cluster name (used as a resource prefix throughout)."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS cluster API server endpoint."
  value       = module.eks.cluster_endpoint
}

output "cluster_version" {
  description = "Kubernetes version of the cluster."
  value       = module.eks.cluster_version
}

output "cluster_arn" {
  description = "ARN of the EKS cluster (referenced by fixtures for Access Entry calls)."
  value       = module.eks.cluster_arn
}

output "region" {
  description = "AWS region the cluster is in."
  value       = var.region
}

output "account_id" {
  description = "AWS account ID — fixtures use this to build IAM role ARNs."
  value       = data.aws_caller_identity.current.account_id
}

output "oidc_provider_arn" {
  description = "ARN of the IAM OIDC provider associated with the cluster — fixtures use this for IRSA trust policies."
  value       = module.eks.oidc_provider_arn
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL (https://...) — fixtures use the hostname portion for IRSA trust-policy conditions."
  value       = module.eks.cluster_oidc_issuer_url
}

output "vpc_id" {
  description = "VPC ID hosting the cluster."
  value       = module.vpc.vpc_id
}

output "ebs_csi_role_arn" {
  description = "IAM role assumed by the EBS CSI controller via Pod Identity (clean control example)."
  value       = module.ebs_csi_role.role_arn
}

output "vuln_ecr_repo_uris" {
  description = "ECR repository URIs for the four vulnerable images. Push targets for terraform/fixtures/security/docker-pull-push.sh."
  value = {
    for k, r in aws_ecr_repository.vuln : k => r.repository_url
  }
}

output "kubeconfig_command" {
  description = "Run this to add the cluster to your local kubeconfig."
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name} --alias ${module.eks.cluster_name}"
}

output "node_ami_release_version" {
  description = "Resolved AMI release version on the node group (latest from SSM if ami_release_version was empty, else your override)."
  # nonsensitive(): aws_ssm_parameter.value is always marked sensitive (SSM
  # can hold secrets), but an EKS-optimized AMI release version string is
  # public catalog data. Unwrap so `terraform output` actually prints it.
  value = var.ami_release_version != "" ? var.ami_release_version : nonsensitive(data.aws_ssm_parameter.ami_release_version_latest.value)
}
