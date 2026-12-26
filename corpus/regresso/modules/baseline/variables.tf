variable "project_name" {
  description = "Project name prefix for resource naming"
  type        = string
}

# Drift toggles — existing

variable "drift_cloudtrail_disabled" {
  type = bool
}

variable "drift_kms_compute_rotation_disabled" {
  type = bool
}

variable "drift_ec2_imdsv1" {
  type = bool
}

variable "drift_sns_no_encryption" {
  type = bool
}

# Drift toggles — new

variable "drift_iam_weak_password" {
  type = bool
}

variable "drift_ami_public_sharing" {
  type = bool
}

variable "drift_serial_console_enabled" {
  type = bool
}

variable "drift_log_retention_reduced" {
  type = bool
}

variable "drift_emr_public_access" {
  type = bool
}

variable "drift_kms_compute_key_disabled" {
  type = bool
}

variable "drift_ebs_encryption_default" {
  type = bool
}

variable "drift_ebs_unencrypted" {
  description = "When true, also disables EBS encryption by default so launch template can create unencrypted volumes"
  type        = bool
  default     = false
}

variable "drift_ebs_default_kms_reset" {
  type = bool
}

variable "drift_ebs_snapshot_public" {
  type = bool
}

variable "drift_cloudtrail_no_validation" {
  type = bool
}

variable "drift_config_recorder_disabled" {
  type = bool
}

variable "drift_s3_versioning_disabled" {
  type = bool
}

variable "drift_data_protection_disabled" {
  type = bool
}

variable "drift_cost_anomaly_disabled" {
  type = bool
}

variable "drift_security_contact_removed" {
  type = bool
}

variable "drift_s3_logging_disabled" {
  type = bool
}

variable "drift_s3_acl_public" {
  type = bool
}

variable "drift_s3_public_policy" {
  type = bool
}

variable "drift_cloudtrail_not_multiregion" {
  type = bool
}

variable "drift_cloudtrail_no_kms" {
  type = bool
}

variable "drift_cloudtrail_alarm_disabled" {
  type = bool
}

# Manual remediation drift toggles

variable "drift_iam_user_admin" {
  type = bool
}

variable "drift_iam_group_admin" {
  type = bool
}

variable "drift_iam_notaction" {
  type = bool
}

variable "drift_cross_account_no_external_id" {
  type = bool
}

variable "drift_iam_user_can_edit_policies" {
  type = bool
}

variable "drift_unnecessary_iam_user" {
  type = bool
}

variable "drift_kms_cross_account" {
  type = bool
}

# Auto-remediation drift toggles (88, 92)

variable "drift_kms_short_deletion_window" {
  type = bool
}

variable "drift_sns_no_delivery_logging" {
  type = bool
}

# New scenarios (75, 76, 98)

variable "drift_kms_no_source_condition" {
  type = bool
}

variable "drift_developer_cloudshell" {
  type = bool
}

variable "drift_iam_passrole_no_condition" {
  type = bool
}

# New scenarios (100-101)

variable "drift_s3_object_lock_short_retention" {
  type = bool
}

variable "drift_s3_replication_disabled" {
  type = bool
}

variable "replica_region" {
  description = "AWS region for S3 cross-region replication destination"
  type        = string
}

# New scenarios (102-104)

variable "drift_iam_access_key_active_no_use" {
  type = bool
}

variable "drift_iam_multiple_access_keys" {
  type = bool
}

variable "drift_s3_no_lifecycle" {
  type = bool
}

# IAM privilege escalation (110-112)

variable "drift_iam_create_policy_version" {
  type = bool
}

variable "drift_lambda_passrole_admin" {
  type = bool
}

variable "drift_iam_update_assume_role_policy" {
  type = bool
}
