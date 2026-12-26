# General

variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-\\d$", var.aws_region))
    error_message = "aws_region must be a valid AWS region identifier (e.g., us-east-1)."
  }
}

variable "allowed_account_ids" {
  description = "AWS account IDs where Regresso can deploy (safety check). Leave empty to allow any account."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for id in var.allowed_account_ids : can(regex("^\\d{12}$", id))
    ])
    error_message = "Each account ID must be exactly 12 digits."
  }
}

variable "project_name" {
  description = "Project name used as prefix for resource naming"
  type        = string
  default     = "regresso"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.project_name))
    error_message = "project_name must be 2-21 lowercase alphanumeric characters or hyphens, starting with a letter."
  }
}

variable "owner" {
  description = "Resource owner tag (team or individual)"
  type        = string
  default     = "security-team"
}

variable "vpc_cidr" {
  description = "CIDR block for the three-tier VPC"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block (e.g., 10.0.0.0/16)."
  }
}

variable "enable_nat_gateway" {
  description = "Create NAT gateway for private subnet outbound internet. Required for drift scenario #66 (nat_route_deleted). Expensive (~$32/mo) — disable during development."
  type        = bool
  default     = false
}

variable "replica_region" {
  description = "AWS region for S3 cross-region replication destination. Must differ from aws_region."
  type        = string
  default     = "us-west-2"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-\\d$", var.replica_region))
    error_message = "replica_region must be a valid AWS region identifier (e.g., us-west-2)."
  }
}

# =============================================================================
# Remediation control
# =============================================================================

variable "auto_remediate" {
  description = "Enable automatic remediation. When false, Lambda detects drift but does not fix it."
  type        = bool
  default     = true
}

# =============================================================================
# Drift toggles — flip to true to simulate the misconfiguration
# =============================================================================
# Each of the 104 scenarios gets its own explicit bool variable with a
# description. A map(bool) would be shorter but would collapse the per-scenario
# documentation into a separate file. This file is intentionally a catalog:
# discoverability and inline documentation beat DRY for an educational repo.
# =============================================================================

# -- Baseline (account hardening) --------------------------------------------

variable "drift_s3_public" {
  description = "Drift 1: Disable S3 Block Public Access on the assets bucket"
  type        = bool
  default     = false
}

variable "drift_cloudtrail_disabled" {
  description = "Drift 2: Disable CloudTrail logging"
  type        = bool
  default     = false
}

variable "drift_kms_compute_rotation_disabled" {
  description = "Drift 3: Disable KMS automatic key rotation on the compute key"
  type        = bool
  default     = false
}

variable "drift_iam_wildcard" {
  description = "Drift 4: Attach wildcard (*) IAM policy to the demo role"
  type        = bool
  default     = false
}

variable "drift_ec2_imdsv1" {
  description = "Drift 5: Allow IMDSv1 on account-level instance metadata defaults"
  type        = bool
  default     = false
}

variable "drift_sns_no_encryption" {
  description = "Drift 6: Remove KMS encryption from SNS topic"
  type        = bool
  default     = false
}

variable "drift_iam_weak_password" {
  description = "Drift 7: Weaken IAM account password policy"
  type        = bool
  default     = false
}

variable "drift_ami_public_sharing" {
  description = "Drift 8: Allow public AMI sharing"
  type        = bool
  default     = false
}

variable "drift_serial_console_enabled" {
  description = "Drift 9: Enable EC2 serial console access"
  type        = bool
  default     = false
}

variable "drift_log_retention_reduced" {
  description = "Drift 10: Reduce CloudWatch log retention to 1 day"
  type        = bool
  default     = false
}

variable "drift_emr_public_access" {
  description = "Drift 26: Disable EMR Block Public Access at account level"
  type        = bool
  default     = false
}

variable "drift_kms_compute_key_disabled" {
  description = "Drift 30: Disable the compute KMS key"
  type        = bool
  default     = false
}

variable "drift_ebs_encryption_default" {
  description = "Drift 27: Disable EBS encryption by default"
  type        = bool
  default     = false
}

variable "drift_ebs_default_kms_reset" {
  description = "Drift 28: Reset EBS default KMS key to AWS-managed"
  type        = bool
  default     = false
}

variable "drift_ebs_snapshot_public" {
  description = "Drift 29: Allow EBS snapshot public access"
  type        = bool
  default     = false
}

variable "drift_cloudtrail_no_validation" {
  description = "Drift 31: Disable CloudTrail log file validation"
  type        = bool
  default     = false
}

variable "drift_config_recorder_disabled" {
  description = "Drift 36: Stop AWS Config recorder"
  type        = bool
  default     = false
}

variable "drift_s3_versioning_disabled" {
  description = "Drift 37: Suspend S3 bucket versioning on access logs bucket"
  type        = bool
  default     = false
}

variable "drift_data_protection_disabled" {
  description = "Drift 39: Remove CloudWatch log data protection policy"
  type        = bool
  default     = false
}

variable "drift_cost_anomaly_disabled" {
  description = "Drift 40: Disable cost anomaly alerts by setting threshold to $999999"
  type        = bool
  default     = false
}

variable "drift_security_contact_removed" {
  description = "Drift 41: Remove security alternate contact"
  type        = bool
  default     = false
}

variable "drift_s3_logging_disabled" {
  description = "Drift 55: Remove S3 access logging from CloudTrail bucket"
  type        = bool
  default     = false
}

variable "drift_cloudtrail_not_multiregion" {
  description = "Drift 57: Disable CloudTrail multi-region logging"
  type        = bool
  default     = false
}

variable "drift_cloudtrail_no_kms" {
  description = "Drift 58: Remove KMS encryption from CloudTrail"
  type        = bool
  default     = false
}

variable "drift_cloudtrail_alarm_disabled" {
  description = "Drift 59: Remove CloudTrail config changes CloudWatch alarm"
  type        = bool
  default     = false
}

# -- Three-Tier Environment --------------------------------------------------

variable "drift_sg_ssh_open" {
  description = "Drift 11: Open SSH (port 22) to 0.0.0.0/0 on the EC2 security group"
  type        = bool
  default     = false
}

variable "drift_vpc_no_flow_logs" {
  description = "Drift 12: Delete VPC flow logs"
  type        = bool
  default     = false
}

variable "drift_default_sg_open" {
  description = "Drift 13: Add allow-all ingress to default security group"
  type        = bool
  default     = false
}

variable "drift_rds_public" {
  description = "Drift 14: Make RDS instance publicly accessible"
  type        = bool
  default     = false
}

variable "drift_rds_no_deletion_protection" {
  description = "Drift 15: Disable RDS deletion protection"
  type        = bool
  default     = false
}

variable "drift_ebs_unencrypted" {
  description = "Drift 16: Disable EBS default encryption in account settings"
  type        = bool
  default     = false
}

variable "drift_ec2_public_ip" {
  description = "Drift 17: Launch template allows public IP on ASG instances"
  type        = bool
  default     = false
}

variable "drift_alb_insecure_tls" {
  description = "Drift 32: Downgrade ALB HTTPS listener to deprecated TLS policy"
  type        = bool
  default     = false
}

variable "drift_alarm_actions_disabled" {
  description = "Drift 38: Disable CloudWatch alarm actions on three-tier alarms"
  type        = bool
  default     = false
}

variable "drift_nat_route_deleted" {
  description = "Drift 33: Remove NAT gateway route from private route table"
  type        = bool
  default     = false
}

variable "drift_sg_alb_to_public" {
  description = "Drift 42: Change EC2 SG inbound source from ALB to 0.0.0.0/0"
  type        = bool
  default     = false
}

variable "drift_nacl_ssh_deny_removed" {
  description = "Drift 43: Remove NACL SSH deny rule from private subnets"
  type        = bool
  default     = false
}

variable "drift_sg_deceptive_description" {
  description = "Drift 44: Change SG rule description to deceptive text"
  type        = bool
  default     = false
}

variable "drift_rds_backup_short" {
  description = "Drift 45: Reduce RDS backup retention to 1 day"
  type        = bool
  default     = false
}

variable "drift_rds_instance_type_changed" {
  description = "Drift 46: Change RDS instance type from db.t3.micro to db.t3.medium"
  type        = bool
  default     = false
}

variable "drift_rds_sg_egress_open" {
  description = "Drift 47: Add unrestricted egress rule to RDS security group"
  type        = bool
  default     = false
}

variable "drift_s3_encryption_disabled" {
  description = "Drift 48: Downgrade S3 assets bucket encryption from KMS to AES256"
  type        = bool
  default     = false
}

variable "drift_nacl_allow_all" {
  description = "Drift 49: Change private subnet NACL to allow all inbound traffic"
  type        = bool
  default     = false
}

variable "drift_s3_no_https" {
  description = "Drift 50: Remove HTTPS enforcement policy from S3 assets bucket"
  type        = bool
  default     = false
}

variable "drift_rds_backup_disabled" {
  description = "Drift 51: Disable RDS automated backups entirely"
  type        = bool
  default     = false
}

variable "drift_ec2_default_sg_attached" {
  description = "Drift 52: Attach default security group to EC2 launch template"
  type        = bool
  default     = false
}

variable "drift_s3_acl_public" {
  description = "Drift 53: Set S3 assets bucket ACL to public-read"
  type        = bool
  default     = false
}

variable "drift_s3_public_policy" {
  description = "Drift 54: Add public GetObject policy to CloudTrail audit log bucket"
  type        = bool
  default     = false
}

variable "drift_rds_sg_unrestricted" {
  description = "Drift 56: Open RDS SG to 0.0.0.0/0 on port 3306"
  type        = bool
  default     = false
}

# -- Serverless Web App ------------------------------------------------------

variable "drift_cloudfront_http" {
  description = "Drift 18: CloudFront allows HTTP (no HTTPS redirect)"
  type        = bool
  default     = false
}

variable "drift_apigw_no_auth" {
  description = "Drift 19: API Gateway with no authorization"
  type        = bool
  default     = false
}

variable "drift_apigw_no_logging" {
  description = "Drift 20: API Gateway access logging disabled"
  type        = bool
  default     = false
}

variable "drift_lambda_public" {
  description = "Drift 21: Lambda function URL with no authentication"
  type        = bool
  default     = false
}

variable "drift_dynamodb_no_pitr" {
  description = "Drift 22: Disable DynamoDB point-in-time recovery"
  type        = bool
  default     = false
}

variable "drift_cloudfront_no_waf" {
  description = "Drift 34: Disassociate AWS WAF from CloudFront distribution"
  type        = bool
  default     = false
}

variable "drift_apigw_no_throttling" {
  description = "Drift 35: Remove API Gateway stage throttling limits"
  type        = bool
  default     = false
}

# -- Event-Driven Microservices ----------------------------------------------

variable "drift_sqs_no_encryption" {
  description = "Drift 23: SQS queue without KMS encryption"
  type        = bool
  default     = false
}

variable "drift_sqs_public_policy" {
  description = "Drift 24: SQS queue with public access policy"
  type        = bool
  default     = false
}

variable "drift_event_dlq_disabled" {
  description = "Drift 25: SQS dead-letter queue removed"
  type        = bool
  default     = false
}

# -- Manual remediation scenarios (detection-only) ----------------------------

# IAM

variable "drift_iam_user_admin" {
  description = "Drift 60: IAM user has AdministratorAccess policy attached"
  type        = bool
  default     = false
}

variable "drift_iam_group_admin" {
  description = "Drift 61: IAM group has AdministratorAccess policy attached"
  type        = bool
  default     = false
}

variable "drift_iam_notaction" {
  description = "Drift 62: IAM policy uses Allow + NotAction (overly permissive)"
  type        = bool
  default     = false
}

variable "drift_cross_account_no_external_id" {
  description = "Drift 63: Cross-account IAM role trust lacks ExternalId condition"
  type        = bool
  default     = false
}

variable "drift_iam_user_can_edit_policies" {
  description = "Drift 64: IAM user lacks permissions boundary preventing policy editing"
  type        = bool
  default     = false
}

variable "drift_unnecessary_iam_user" {
  description = "Drift 65: Unnecessary IAM user with console access (should use SSO)"
  type        = bool
  default     = false
}

# Network

variable "drift_sg_unrestricted_egress" {
  description = "Drift 66: Security group allows unrestricted outbound on all ports"
  type        = bool
  default     = false
}

# RDS

variable "drift_rds_event_subscription_deleted" {
  description = "Drift 68: Delete RDS event subscription — lose failover/failure/maintenance alerts"
  type        = bool
  default     = false
}

variable "drift_rds_no_transport_encryption" {
  description = "Drift 69: RDS transport encryption (TLS) not enforced via parameter group"
  type        = bool
  default     = false
}

variable "drift_rds_no_enhanced_monitoring" {
  description = "Drift 70: RDS enhanced monitoring disabled"
  type        = bool
  default     = false
}

variable "drift_rds_no_iam_auth" {
  description = "Drift 71: RDS IAM database authentication disabled"
  type        = bool
  default     = false
}

# KMS

variable "drift_kms_cross_account" {
  description = "Drift 72: KMS key policy allows cross-account access"
  type        = bool
  default     = false
}

# EC2 / ASG

variable "drift_ec2_no_iam_role" {
  description = "Drift 73: EC2 instances launched without IAM instance profile"
  type        = bool
  default     = false
}

variable "drift_asg_no_launch_template" {
  description = "Drift 74: Auto Scaling group uses launch configuration instead of launch template"
  type        = bool
  default     = false
}

# --- New auto-remediation scenarios (78-94) ---

# RDS

variable "drift_rds_no_auto_minor_upgrade" {
  description = "Drift 77: RDS auto minor version upgrade disabled"
  type        = bool
  default     = false
}


# CloudFront

variable "drift_cloudfront_no_root_object" {
  description = "Drift 78: CloudFront default root object removed"
  type        = bool
  default     = false
}

variable "drift_cloudfront_no_logging" {
  description = "Drift 79: CloudFront access logging disabled"
  type        = bool
  default     = false
}

# KMS

variable "drift_kms_short_deletion_window" {
  description = "Drift 80: Schedule KMS compute key for deletion (7-day window)"
  type        = bool
  default     = false
}

# Lambda

variable "drift_lambda_public_policy" {
  description = "Drift 81: Lambda resource-based policy allows public invocation"
  type        = bool
  default     = false
}

variable "drift_lambda_zero_concurrency" {
  description = "Drift 82: Lambda reserved concurrency set to zero (throttles all)"
  type        = bool
  default     = false
}

variable "drift_lambda_plaintext_secret" {
  description = "Drift 83: Lambda environment variable contains plaintext secret"
  type        = bool
  default     = false
}

# SNS

variable "drift_sns_no_delivery_logging" {
  description = "Drift 84: SNS delivery status logging disabled"
  type        = bool
  default     = false
}

# --- New scenarios (75-76, 95-99) ---

# KMS

variable "drift_kms_no_source_condition" {
  description = "Drift 75: Remove aws:SourceAccount condition from KMS storage key policy (data perimeter breach)"
  type        = bool
  default     = false
}

# IAM

variable "drift_developer_cloudshell" {
  description = "Drift 76: Attach AWSCloudShellFullAccess to ec2-developers group"
  type        = bool
  default     = false
}

variable "drift_iam_passrole_no_condition" {
  description = "Drift 89: Remove iam:PassedToService condition from IAM PassRole grants"
  type        = bool
  default     = false
}

# VPC / S3

variable "drift_s3_endpoint_wildcard" {
  description = "Drift 86: S3 gateway endpoint policy allows Action:* Resource:*"
  type        = bool
  default     = false
}

variable "drift_s3_no_vpce_restriction" {
  description = "Drift 87: Remove DenyNonVPCEAccess from S3 assets bucket policy"
  type        = bool
  default     = false
}

variable "drift_s3_no_kms_pinning" {
  description = "Drift 88: Remove KMS key pinning from S3 assets bucket policy"
  type        = bool
  default     = false
}

variable "drift_s3_no_ssec_deny" {
  description = "Drift 103: Remove SSE-C deny from S3 assets bucket policy (Codefinger ransomware protection)"
  type        = bool
  default     = false
}

# RDS

variable "drift_rds_general_log" {
  description = "Drift 90: Enable MySQL general query log (PII exposure risk)"
  type        = bool
  default     = false
}

# S3

variable "drift_s3_object_lock_short_retention" {
  description = "Drift 91: Shorten S3 Object Lock retention from 365 days to 1 day"
  type        = bool
  default     = false
}

variable "drift_s3_replication_disabled" {
  description = "Drift 92: Delete S3 cross-region replication from CloudTrail bucket"
  type        = bool
  default     = false
}

# IAM access keys

variable "drift_iam_access_key_active_no_use" {
  description = "Drift 93: IAM access key active but never used or unused 45+ days"
  type        = bool
  default     = false
}

variable "drift_iam_multiple_access_keys" {
  description = "Drift 94: Multiple active access keys for the same IAM user"
  type        = bool
  default     = false
}

# WAF

variable "drift_waf_no_rate_limit" {
  description = "Drift 95: Remove WAF rate-based rule from web ACL"
  type        = bool
  default     = false
}

# Lambda

variable "drift_lambda_no_tracing" {
  description = "Drift 96: Disable Lambda X-Ray tracing"
  type        = bool
  default     = false
}

# WAF

variable "drift_waf_no_logging" {
  description = "Drift 97: Disable WAF request logging"
  type        = bool
  default     = false
}

# S3

variable "drift_s3_no_lifecycle" {
  description = "Drift 98: Delete lifecycle rules from CloudTrail bucket"
  type        = bool
  default     = false
}

# Secrets Manager

variable "drift_secretsmanager_no_rotation" {
  description = "Drift 99: Disable Secrets Manager automatic rotation on RDS secret"
  type        = bool
  default     = false
}

# IAM privilege escalation

variable "drift_iam_create_policy_version" {
  description = "Drift 100: App developer can create IAM policy versions (privilege escalation to admin)"
  type        = bool
  default     = false
}

variable "drift_lambda_passrole_admin" {
  description = "Drift 101: EC2 developers can create Lambda functions (PassRole to exfiltrate secrets)"
  type        = bool
  default     = false
}

variable "drift_iam_update_assume_role_policy" {
  description = "Drift 102: App developer can rewrite IAM role trust policies (SIEM role hijack)"
  type        = bool
  default     = false
}

# IAM trust policy weakening

variable "drift_ec2_trust_wildcard_principal" {
  description = "Drift 10: EC2 role trust policy allows any AWS principal (wildcard *)"
  type        = bool
  default     = false
}

variable "drift_ec2_trust_no_source_account" {
  description = "Drift 20: EC2 role trust policy lacks aws:SourceAccount condition (confused deputy)"
  type        = bool
  default     = false
}

# RDS network exposure

variable "drift_rds_public_subnet" {
  description = "Drift 104: Attach RDS to a DB subnet group containing public (IGW-routed) subnets"
  type        = bool
  default     = false
}
