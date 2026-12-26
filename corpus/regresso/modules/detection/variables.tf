variable "project_name" {
  description = "Project name prefix for all resources"
  type        = string
}

variable "kms_observability_key_arn" {
  description = "KMS observability key ARN for CloudWatch log encryption"
  type        = string
}

variable "auto_remediate" {
  description = "Enable automatic remediation. When false, Lambda detects drift but does not fix it."
  type        = bool
  default     = true
}

# =============================================================================
# Baseline resource identifiers
# =============================================================================

variable "s3_bucket_id" {
  description = "CloudTrail S3 bucket name (drifts 1, 37, 55, 57-58, 96-97, 108)"
  type        = string
}

variable "s3_bucket_arn" {
  description = "CloudTrail S3 bucket ARN — used for IAM policy scoping"
  type        = string
}

variable "access_logs_bucket_arn" {
  description = "Access logs S3 bucket ARN — used for IAM policy scoping"
  type        = string
}

variable "cloudtrail_name" {
  description = "CloudTrail trail name (drift 2)"
  type        = string
}

variable "cloudtrail_arn" {
  description = "CloudTrail trail ARN — used for IAM policy scoping"
  type        = string
}

variable "kms_key_id" {
  description = "Compute KMS key ID (drifts 3, 30, 85)"
  type        = string
}

variable "kms_key_arn" {
  description = "Compute KMS key ARN — used for IAM policy scoping"
  type        = string
}

variable "iam_role_name" {
  description = "EC2 instance role name — wildcard policy drift target (drift 4)"
  type        = string
}

variable "iam_role_arn" {
  description = "EC2 instance role ARN — used for IAM policy scoping"
  type        = string
}

variable "iam_policy_name" {
  description = "Wildcard drift policy name on EC2 role (drift 4)"
  type        = string
}

variable "sns_topic_arn" {
  description = "SNS alerts topic ARN (drifts 6, 89)"
  type        = string
}

variable "cloudwatch_log_group_name" {
  description = "CloudTrail CloudWatch log group name (drifts 10, 39, 59)"
  type        = string
}

variable "cloudwatch_log_group_arn" {
  description = "CloudTrail CloudWatch log group ARN — used for IAM policy scoping"
  type        = string
}

variable "config_recorder_name" {
  description = "AWS Config recorder name (drift 36)"
  type        = string
}

variable "cost_anomaly_subscription_arn" {
  description = "Cost anomaly detection subscription ARN (drift 40)"
  type        = string
}

# =============================================================================
# Three-tier resource identifiers
# =============================================================================

variable "three_tier_vpc_id" {
  description = "Three-tier VPC ID (drift 12 — flow logs detection)"
  type        = string
}

variable "ec2_security_group_id" {
  description = "EC2 instance security group ID (drifts 11, 42, 66)"
  type        = string
}

variable "default_security_group_id" {
  description = "VPC default security group ID (drift 13)"
  type        = string
}

variable "launch_template_id" {
  description = "EC2 launch template ID (drifts 5, 16, 17, 52, 73)"
  type        = string
}

variable "asg_name" {
  description = "Auto Scaling Group name (drifts 74, launch template updates)"
  type        = string
}

variable "three_tier_rds_instance_id" {
  description = "RDS instance identifier (drifts 14-15, 45-47, 51, 56, 68-71, 77, 78-80)"
  type        = string
}

variable "three_tier_rds_instance_arn" {
  description = "RDS instance ARN — used for IAM policy scoping"
  type        = string
}

variable "alb_https_listener_arn" {
  description = "ALB HTTPS listener ARN (drift 32 — TLS policy downgrade)"
  type        = string
}

variable "private_route_table_id" {
  description = "Private subnet route table ID (drift 33 — NAT route deletion)"
  type        = string
}

variable "nat_gateway_id" {
  description = "NAT gateway ID (drift 33 — route restoration target)"
  type        = string
}

variable "three_tier_alarm_names" {
  description = "List of CloudWatch alarm names for the three-tier environment (drift 38)"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "ALB security group ID (drift 42 — source reference for EC2 SG)"
  type        = string
}

variable "rds_security_group_id" {
  description = "RDS security group ID (drifts 47, 56)"
  type        = string
}

variable "private_nacl_id" {
  description = "Private subnet NACL ID (drifts 43, 49)"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block — used to restore scoped SG/NACL rules"
  type        = string
}

variable "s3_assets_bucket_id" {
  description = "Three-tier assets S3 bucket name (drifts 48, 50, 53-54, 96-93)"
  type        = string
}

variable "s3_assets_bucket_arn" {
  description = "Three-tier assets S3 bucket ARN — used for IAM policy scoping"
  type        = string
}

variable "kms_storage_key_arn" {
  description = "Storage KMS key ARN (drifts 48, 93 — S3 encryption pinning)"
  type        = string
}

variable "access_logs_bucket_id" {
  description = "S3 access logs bucket name (drift 55 — logging target)"
  type        = string
}

# =============================================================================
# Serverless resource identifiers
# =============================================================================

variable "cloudfront_distribution_id" {
  description = "CloudFront distribution ID (drifts 18, 34, 83-84)"
  type        = string
}

variable "cloudfront_distribution_arn" {
  description = "CloudFront distribution ARN — used for IAM policy scoping"
  type        = string
}

variable "api_gateway_rest_api_id" {
  description = "API Gateway REST API ID (drifts 19-20, 35)"
  type        = string
}

variable "api_gateway_rest_api_name" {
  description = "API Gateway REST API name — passed to Lambda env vars"
  type        = string
}

variable "api_gateway_stage_name" {
  description = "API Gateway deployment stage name (drifts 20, 35)"
  type        = string
}

variable "apigw_log_group_arn" {
  description = "API Gateway access log CloudWatch log group ARN (drift 20)"
  type        = string
}

variable "serverless_lambda_function_name" {
  description = "Serverless app Lambda function name (drifts 21, 86, 88, 102)"
  type        = string
}

variable "serverless_lambda_function_arn" {
  description = "Serverless app Lambda function ARN — used for IAM policy scoping"
  type        = string
}

variable "serverless_dynamodb_table_name" {
  description = "Serverless app DynamoDB table name (drift 22)"
  type        = string
}

variable "serverless_dynamodb_table_arn" {
  description = "Serverless app DynamoDB table ARN — used for IAM policy scoping"
  type        = string
}

variable "waf_web_acl_arn" {
  description = "WAF web ACL ARN (drifts 34, 101, 107)"
  type        = string
}

# =============================================================================
# Event-driven resource identifiers
# =============================================================================

variable "sqs_queue_url" {
  description = "SQS queue URL (drifts 23-24)"
  type        = string
}

variable "sqs_queue_arn" {
  description = "SQS queue ARN — used for IAM policy scoping"
  type        = string
}

variable "sqs_queue_name" {
  description = "SQS queue name — passed to Lambda env vars"
  type        = string
}

variable "sqs_dlq_arn" {
  description = "SQS dead-letter queue ARN (drift 25 — redrive policy target)"
  type        = string
}

# =============================================================================
# Manual remediation resource identifiers (drifts 60-76)
# =============================================================================

variable "iam_demo_user_name" {
  description = "Demo IAM user name (drift 60 — S3 auditor privilege escalation)"
  type        = string
}

variable "iam_demo_user_arn" {
  description = "Demo IAM user ARN"
  type        = string
}

variable "iam_demo_group_name" {
  description = "Demo IAM group name (drifts 61, 76 — group policy detection)"
  type        = string
}

variable "iam_demo_group_arn" {
  description = "Demo IAM group ARN — used for IAM policy scoping"
  type        = string
}

variable "iam_notaction_policy_arn" {
  description = "NotAction IAM policy ARN (drift 62 — Allow+NotAction detection)"
  type        = string
}

variable "iam_notaction_policy_name" {
  description = "NotAction IAM policy name (drift 62)"
  type        = string
}

variable "iam_cross_account_role_name" {
  description = "Cross-account trust role name (drift 63 — missing ExternalId)"
  type        = string
}

variable "iam_cross_account_role_arn" {
  description = "Cross-account trust role ARN"
  type        = string
}

variable "iam_dev_user_name" {
  description = "Developer IAM user name (drift 64 — permissions boundary removal)"
  type        = string
}

variable "iam_dev_user_arn" {
  description = "Developer IAM user ARN"
  type        = string
}

variable "iam_permissions_boundary_arn" {
  description = "Permissions boundary policy ARN (drift 64 — expected boundary)"
  type        = string
}

variable "iam_legacy_user_name" {
  description = "Legacy IAM user name (drifts 65, 98-100 — console login, access keys)"
  type        = string
}

variable "iam_legacy_user_arn" {
  description = "Legacy IAM user ARN — used for IAM policy scoping"
  type        = string
}

variable "rds_parameter_group_name" {
  description = "RDS parameter group name (drifts 69, 95 — transport encryption, general log)"
  type        = string
}

variable "rds_event_subscription_name" {
  description = "RDS event subscription name (drift 68 — subscription deletion)"
  type        = string
}

variable "rds_monitoring_role_arn" {
  description = "RDS Enhanced Monitoring IAM role ARN (drift 70 — monitoring remediation)"
  type        = string
}

variable "ec2_instance_profile_name" {
  description = "EC2 instance profile name (drift 73 — profile removal detection)"
  type        = string
}

variable "ec2_role_name" {
  description = "EC2 IAM role name (drift 73 — instance profile association)"
  type        = string
}

# =============================================================================
# Auto-remediation resources (drifts 77-91)
# =============================================================================

variable "event_processor_function_name" {
  description = "Event processor Lambda function name (drifts 81-87)"
  type        = string
}

variable "event_processor_function_arn" {
  description = "Event processor Lambda function ARN — used for IAM policy scoping"
  type        = string
}

variable "sns_delivery_logging_role_arn" {
  description = "SNS delivery status logging IAM role ARN (drift 81)"
  type        = string
}

variable "access_logs_bucket_domain" {
  description = "S3 access logs bucket domain (drift 79 — CloudFront logging target)"
  type        = string
}

# =============================================================================
# Detection resources (drifts 75-76, 92-95)
# =============================================================================

variable "s3_vpc_endpoint_id" {
  description = "S3 gateway VPC endpoint ID (drifts 86-96)"
  type        = string
}

variable "kms_storage_key_id" {
  description = "Storage KMS key ID (drift 75 — key policy source condition detection)"
  type        = string
}

# =============================================================================
# S3 replication resources (drifts 91-97)
# =============================================================================

variable "cloudtrail_replica_bucket_arn" {
  description = "CloudTrail replica S3 bucket ARN in secondary region (drift 89)"
  type        = string
}

variable "replication_role_arn" {
  description = "S3 replication IAM role ARN (drift 89 — PassRole target)"
  type        = string
}

variable "replica_kms_key_arn" {
  description = "Replica region KMS key ARN for S3 replication encryption (drift 89)"
  type        = string
}

# =============================================================================
# IAM access key resources (drifts 96-100)
# =============================================================================

variable "legacy_access_key_id" {
  description = "Legacy user's primary access key ID (drifts 96-99)"
  type        = string
}

variable "legacy_second_access_key_id" {
  description = "Legacy user's second access key ID (drift 91 — multiple keys detection)"
  type        = string
}

# =============================================================================
# WAF logging (drifts 95-107)
# =============================================================================

variable "waf_log_group_arn" {
  description = "WAF request logging CloudWatch log group ARN (drift 93)"
  type        = string
}

# =============================================================================
# Secrets Manager (drift 95)
# =============================================================================

variable "rds_master_user_secret_arn" {
  description = "RDS master user Secrets Manager secret ARN (drift 95 — rotation)"
  type        = string
}
