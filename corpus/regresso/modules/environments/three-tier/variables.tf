variable "project_name" {
  type = string
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "kms_compute_key_arn" {
  description = "KMS compute key ARN for EBS encryption"
  type        = string
}

variable "kms_observability_key_arn" {
  description = "KMS observability key ARN for CloudWatch log groups"
  type        = string
}

variable "kms_storage_key_arn" {
  description = "KMS storage key ARN for RDS and S3 encryption"
  type        = string
}

variable "access_logs_bucket_id" {
  description = "S3 bucket ID for ALB access logs"
  type        = string
}

variable "sns_topic_arn" {
  description = "SNS topic ARN from baseline for monitoring alarms"
  type        = string
}

variable "enable_nat_gateway" {
  description = "Create NAT gateway for private subnet outbound internet. Expensive (~$32/mo) — disable during development."
  type        = bool
  default     = false
}

# Drift toggles

variable "drift_s3_public" {
  type = bool
}

variable "drift_iam_wildcard" {
  type = bool
}

variable "drift_sg_ssh_open" {
  type = bool
}

variable "drift_vpc_no_flow_logs" {
  type = bool
}

variable "drift_default_sg_open" {
  type = bool
}

variable "drift_rds_public" {
  type = bool
}

variable "drift_rds_public_subnet" {
  type = bool
}

variable "drift_rds_no_deletion_protection" {
  type = bool
}

variable "drift_ebs_unencrypted" {
  type = bool
}

variable "drift_ec2_public_ip" {
  type = bool
}

variable "drift_alb_insecure_tls" {
  type = bool
}

variable "drift_nat_route_deleted" {
  type = bool
}

variable "drift_alarm_actions_disabled" {
  type = bool
}

variable "drift_sg_alb_to_public" {
  type = bool
}

variable "drift_nacl_ssh_deny_removed" {
  type = bool
}

variable "drift_sg_deceptive_description" {
  type = bool
}

variable "drift_rds_backup_short" {
  type = bool
}

variable "drift_rds_instance_type_changed" {
  type = bool
}

variable "drift_rds_sg_egress_open" {
  type = bool
}

variable "drift_s3_encryption_disabled" {
  type = bool
}

variable "drift_nacl_allow_all" {
  type = bool
}

variable "drift_s3_no_https" {
  type = bool
}

variable "drift_rds_backup_disabled" {
  type = bool
}

variable "drift_ec2_default_sg_attached" {
  type = bool
}

variable "drift_s3_acl_public" {
  type = bool
}

variable "drift_rds_sg_unrestricted" {
  type = bool
}

# Manual remediation drift toggles

variable "drift_sg_unrestricted_egress" {
  type = bool
}

variable "drift_rds_event_subscription_deleted" {
  type = bool
}

variable "drift_rds_no_transport_encryption" {
  type = bool
}

variable "drift_rds_no_enhanced_monitoring" {
  type = bool
}

variable "drift_rds_no_iam_auth" {
  type = bool
}

variable "drift_ec2_no_iam_role" {
  type = bool
}

variable "drift_asg_no_launch_template" {
  type = bool
}

# Auto-remediation drift toggles (78, 81-83, 94)

variable "drift_rds_no_auto_minor_upgrade" {
  type = bool
}


# New scenarios (95-97, 99)

variable "drift_s3_endpoint_wildcard" {
  type = bool
}

variable "drift_s3_no_vpce_restriction" {
  type = bool
}

variable "drift_s3_no_kms_pinning" {
  type = bool
}

variable "drift_s3_no_ssec_deny" {
  type = bool
}

variable "drift_rds_general_log" {
  type = bool
}

variable "drift_ec2_trust_wildcard_principal" {
  type = bool
}

variable "drift_ec2_trust_no_source_account" {
  type = bool
}
