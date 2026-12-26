# KMS keys

output "kms_compute_key_id" {
  value = aws_kms_key.compute.key_id
}

output "kms_compute_key_arn" {
  value = aws_kms_key.compute.arn
}

output "kms_observability_key_id" {
  value = aws_kms_key.observability.key_id
}

output "kms_observability_key_arn" {
  value = aws_kms_key.observability.arn
}

output "kms_storage_key_id" {
  value = aws_kms_key.storage.key_id
}

output "kms_storage_key_arn" {
  value = aws_kms_key.storage.arn
}

# S3

output "cloudtrail_bucket_id" {
  value = aws_s3_bucket.cloudtrail.id
}

output "cloudtrail_bucket_arn" {
  value = aws_s3_bucket.cloudtrail.arn
}

output "access_logs_bucket_id" {
  value = aws_s3_bucket.access_logs.id
}

output "access_logs_bucket_arn" {
  value = aws_s3_bucket.access_logs.arn
}

output "access_logs_bucket_domain" {
  value = aws_s3_bucket.access_logs.bucket_regional_domain_name
}

# CloudTrail

output "cloudtrail_name" {
  value = aws_cloudtrail.main.name
}

output "cloudtrail_arn" {
  value = aws_cloudtrail.main.arn
}

# CloudWatch

output "cloudwatch_log_group_name" {
  value = aws_cloudwatch_log_group.cloudtrail.name
}

output "cloudwatch_log_group_arn" {
  value = aws_cloudwatch_log_group.cloudtrail.arn
}

# SNS

output "sns_topic_arn" {
  value = aws_sns_topic.main.arn
}

# Config

output "config_recorder_name" {
  value = aws_config_configuration_recorder.main.name
}

# Cost anomaly

output "cost_anomaly_subscription_arn" {
  value = aws_ce_anomaly_subscription.main.arn
}

output "cost_anomaly_monitor_arn" {
  value = aws_ce_anomaly_monitor.main.arn
}

# IAM drift resources (60-65)

output "iam_demo_user_name" {
  value = aws_iam_user.s3_auditor.name
}

output "iam_demo_user_arn" {
  value = aws_iam_user.s3_auditor.arn
}

output "iam_demo_group_name" {
  value = aws_iam_group.ec2_developers.name
}

output "iam_demo_group_arn" {
  value = aws_iam_group.ec2_developers.arn
}

output "iam_notaction_policy_arn" {
  value = aws_iam_policy.notaction.arn
}

output "iam_notaction_policy_name" {
  value = aws_iam_policy.notaction.name
}

output "iam_cross_account_role_name" {
  value = aws_iam_role.cross_account.name
}

output "iam_cross_account_role_arn" {
  value = aws_iam_role.cross_account.arn
}

output "iam_dev_user_name" {
  value = aws_iam_user.app_developer.name
}

output "iam_dev_user_arn" {
  value = aws_iam_user.app_developer.arn
}

output "iam_permissions_boundary_arn" {
  value = aws_iam_policy.developer_boundary.arn
}

output "iam_legacy_user_name" {
  value = aws_iam_user.legacy.name
}

output "iam_legacy_user_arn" {
  value = aws_iam_user.legacy.arn
}

# SNS delivery logging

output "sns_delivery_logging_role_arn" {
  value = aws_iam_role.sns_delivery_logging.arn
}

# S3 Object Lock / Replication (drifts 100-101)

output "cloudtrail_replica_bucket_arn" {
  value = aws_s3_bucket.cloudtrail_replica.arn
}

output "replication_role_arn" {
  value = aws_iam_role.replication.arn
}

output "replica_kms_key_arn" {
  value = aws_kms_key.replica_storage.arn
}

# IAM access key outputs (drifts 102-104)

output "legacy_access_key_id" {
  value     = aws_iam_access_key.legacy.id
  sensitive = true
}

output "legacy_second_access_key_id" {
  value     = length(aws_iam_access_key.legacy_second) > 0 ? aws_iam_access_key.legacy_second[0].id : ""
  sensitive = true
}
