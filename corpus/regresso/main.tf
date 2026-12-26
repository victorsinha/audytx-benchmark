# Baseline — account hardening, KMS keys, CloudTrail, Config, S3 log buckets

module "baseline" {
  source = "./modules/baseline"

  providers = {
    aws         = aws
    aws.replica = aws.replica
  }

  project_name   = var.project_name
  replica_region = var.replica_region

  # Baseline drift toggles
  drift_cloudtrail_disabled           = var.drift_cloudtrail_disabled
  drift_kms_compute_rotation_disabled = var.drift_kms_compute_rotation_disabled
  drift_ec2_imdsv1                    = var.drift_ec2_imdsv1
  drift_sns_no_encryption             = var.drift_sns_no_encryption
  drift_iam_weak_password             = var.drift_iam_weak_password
  drift_ami_public_sharing            = var.drift_ami_public_sharing
  drift_serial_console_enabled        = var.drift_serial_console_enabled
  drift_log_retention_reduced         = var.drift_log_retention_reduced
  drift_emr_public_access             = var.drift_emr_public_access
  drift_kms_compute_key_disabled      = var.drift_kms_compute_key_disabled
  drift_ebs_encryption_default        = var.drift_ebs_encryption_default
  drift_ebs_unencrypted               = var.drift_ebs_unencrypted
  drift_ebs_default_kms_reset         = var.drift_ebs_default_kms_reset
  drift_ebs_snapshot_public           = var.drift_ebs_snapshot_public
  drift_cloudtrail_no_validation      = var.drift_cloudtrail_no_validation
  drift_config_recorder_disabled      = var.drift_config_recorder_disabled
  drift_s3_versioning_disabled        = var.drift_s3_versioning_disabled
  drift_data_protection_disabled      = var.drift_data_protection_disabled
  drift_cost_anomaly_disabled         = var.drift_cost_anomaly_disabled
  drift_security_contact_removed      = var.drift_security_contact_removed
  drift_s3_logging_disabled           = var.drift_s3_logging_disabled
  drift_cloudtrail_not_multiregion    = var.drift_cloudtrail_not_multiregion
  drift_cloudtrail_no_kms             = var.drift_cloudtrail_no_kms
  drift_cloudtrail_alarm_disabled     = var.drift_cloudtrail_alarm_disabled
  drift_s3_acl_public                 = var.drift_s3_acl_public
  drift_s3_public_policy              = var.drift_s3_public_policy

  # Manual remediation drift toggles (60-65, 72)
  drift_iam_user_admin                 = var.drift_iam_user_admin
  drift_iam_group_admin                = var.drift_iam_group_admin
  drift_iam_notaction                  = var.drift_iam_notaction
  drift_cross_account_no_external_id   = var.drift_cross_account_no_external_id
  drift_iam_user_can_edit_policies     = var.drift_iam_user_can_edit_policies
  drift_unnecessary_iam_user           = var.drift_unnecessary_iam_user
  drift_kms_cross_account              = var.drift_kms_cross_account
  drift_kms_short_deletion_window      = var.drift_kms_short_deletion_window
  drift_sns_no_delivery_logging        = var.drift_sns_no_delivery_logging
  drift_kms_no_source_condition        = var.drift_kms_no_source_condition
  drift_developer_cloudshell           = var.drift_developer_cloudshell
  drift_iam_passrole_no_condition      = var.drift_iam_passrole_no_condition
  drift_s3_object_lock_short_retention = var.drift_s3_object_lock_short_retention
  drift_s3_replication_disabled        = var.drift_s3_replication_disabled
  drift_iam_access_key_active_no_use   = var.drift_iam_access_key_active_no_use
  drift_iam_multiple_access_keys       = var.drift_iam_multiple_access_keys
  drift_s3_no_lifecycle                = var.drift_s3_no_lifecycle
  drift_iam_create_policy_version      = var.drift_iam_create_policy_version
  drift_lambda_passrole_admin          = var.drift_lambda_passrole_admin
  drift_iam_update_assume_role_policy  = var.drift_iam_update_assume_role_policy
}

# Three-tier environment — VPC, ALB, ASG, RDS

module "three_tier" {
  source = "./modules/environments/three-tier"

  project_name              = var.project_name
  vpc_cidr                  = var.vpc_cidr
  enable_nat_gateway        = var.enable_nat_gateway
  kms_compute_key_arn       = module.baseline.kms_compute_key_arn
  kms_observability_key_arn = module.baseline.kms_observability_key_arn
  kms_storage_key_arn       = module.baseline.kms_storage_key_arn
  access_logs_bucket_id     = module.baseline.access_logs_bucket_id
  sns_topic_arn             = module.baseline.sns_topic_arn

  drift_s3_public                  = var.drift_s3_public
  drift_iam_wildcard               = var.drift_iam_wildcard
  drift_sg_ssh_open                = var.drift_sg_ssh_open
  drift_vpc_no_flow_logs           = var.drift_vpc_no_flow_logs
  drift_default_sg_open            = var.drift_default_sg_open
  drift_rds_public                 = var.drift_rds_public
  drift_rds_public_subnet          = var.drift_rds_public_subnet
  drift_rds_no_deletion_protection = var.drift_rds_no_deletion_protection
  drift_ebs_unencrypted            = var.drift_ebs_unencrypted
  drift_ec2_public_ip              = var.drift_ec2_public_ip
  drift_alb_insecure_tls           = var.drift_alb_insecure_tls
  drift_nat_route_deleted          = var.drift_nat_route_deleted
  drift_alarm_actions_disabled     = var.drift_alarm_actions_disabled
  drift_sg_alb_to_public           = var.drift_sg_alb_to_public
  drift_nacl_ssh_deny_removed      = var.drift_nacl_ssh_deny_removed
  drift_sg_deceptive_description   = var.drift_sg_deceptive_description
  drift_rds_backup_short           = var.drift_rds_backup_short
  drift_rds_instance_type_changed  = var.drift_rds_instance_type_changed
  drift_rds_sg_egress_open         = var.drift_rds_sg_egress_open
  drift_s3_encryption_disabled     = var.drift_s3_encryption_disabled
  drift_nacl_allow_all             = var.drift_nacl_allow_all
  drift_s3_no_https                = var.drift_s3_no_https
  drift_rds_backup_disabled        = var.drift_rds_backup_disabled
  drift_ec2_default_sg_attached    = var.drift_ec2_default_sg_attached
  drift_s3_acl_public              = var.drift_s3_acl_public
  drift_rds_sg_unrestricted        = var.drift_rds_sg_unrestricted

  # Manual remediation drift toggles (66, 68-70, 73-74)
  drift_sg_unrestricted_egress         = var.drift_sg_unrestricted_egress
  drift_rds_event_subscription_deleted = var.drift_rds_event_subscription_deleted
  drift_rds_no_transport_encryption    = var.drift_rds_no_transport_encryption
  drift_rds_no_enhanced_monitoring     = var.drift_rds_no_enhanced_monitoring
  drift_rds_no_iam_auth                = var.drift_rds_no_iam_auth
  drift_ec2_no_iam_role                = var.drift_ec2_no_iam_role
  drift_asg_no_launch_template         = var.drift_asg_no_launch_template
  drift_rds_no_auto_minor_upgrade      = var.drift_rds_no_auto_minor_upgrade

  drift_s3_endpoint_wildcard         = var.drift_s3_endpoint_wildcard
  drift_s3_no_vpce_restriction       = var.drift_s3_no_vpce_restriction
  drift_s3_no_kms_pinning            = var.drift_s3_no_kms_pinning
  drift_s3_no_ssec_deny              = var.drift_s3_no_ssec_deny
  drift_rds_general_log              = var.drift_rds_general_log
  drift_ec2_trust_wildcard_principal = var.drift_ec2_trust_wildcard_principal
  drift_ec2_trust_no_source_account  = var.drift_ec2_trust_no_source_account
}

# Serverless Web App — CloudFront + API Gateway + Lambda + DynamoDB

module "serverless" {
  source = "./modules/environments/serverless"

  project_name              = var.project_name
  kms_compute_key_arn       = module.baseline.kms_compute_key_arn
  kms_observability_key_arn = module.baseline.kms_observability_key_arn
  kms_storage_key_arn       = module.baseline.kms_storage_key_arn
  access_logs_bucket_domain = module.baseline.access_logs_bucket_domain
  access_logs_bucket_id     = module.baseline.access_logs_bucket_id

  drift_cloudfront_http           = var.drift_cloudfront_http
  drift_apigw_no_auth             = var.drift_apigw_no_auth
  drift_apigw_no_logging          = var.drift_apigw_no_logging
  drift_lambda_public             = var.drift_lambda_public
  drift_dynamodb_no_pitr          = var.drift_dynamodb_no_pitr
  drift_cloudfront_no_waf         = var.drift_cloudfront_no_waf
  drift_apigw_no_throttling       = var.drift_apigw_no_throttling
  drift_cloudfront_no_root_object = var.drift_cloudfront_no_root_object
  drift_cloudfront_no_logging     = var.drift_cloudfront_no_logging
  drift_lambda_public_policy      = var.drift_lambda_public_policy
  drift_lambda_plaintext_secret   = var.drift_lambda_plaintext_secret
  drift_waf_no_rate_limit         = var.drift_waf_no_rate_limit
  drift_lambda_no_tracing         = var.drift_lambda_no_tracing
  drift_waf_no_logging            = var.drift_waf_no_logging
}

# Event-Driven Microservices — EventBridge + SNS + SQS + Lambda

module "event_driven" {
  source = "./modules/environments/event-driven"

  project_name              = var.project_name
  kms_observability_key_arn = module.baseline.kms_observability_key_arn

  drift_sqs_no_encryption       = var.drift_sqs_no_encryption
  drift_sqs_public_policy       = var.drift_sqs_public_policy
  drift_event_dlq_disabled      = var.drift_event_dlq_disabled
  drift_lambda_zero_concurrency = var.drift_lambda_zero_concurrency
}

# Detection — EventBridge rules + Lambda drift detector

module "detection" {
  source = "./modules/detection"

  project_name              = var.project_name
  kms_observability_key_arn = module.baseline.kms_observability_key_arn
  auto_remediate            = var.auto_remediate

  # Baseline resources
  s3_bucket_id                  = module.baseline.cloudtrail_bucket_id
  s3_bucket_arn                 = module.baseline.cloudtrail_bucket_arn
  access_logs_bucket_arn        = module.baseline.access_logs_bucket_arn
  cloudtrail_name               = module.baseline.cloudtrail_name
  cloudtrail_arn                = module.baseline.cloudtrail_arn
  kms_key_id                    = module.baseline.kms_compute_key_id
  kms_key_arn                   = module.baseline.kms_compute_key_arn
  iam_role_name                 = module.three_tier.ec2_role_name
  iam_role_arn                  = module.three_tier.ec2_role_arn
  iam_policy_name               = "${var.project_name}-ec2-wildcard"
  sns_topic_arn                 = module.baseline.sns_topic_arn
  cloudwatch_log_group_name     = module.baseline.cloudwatch_log_group_name
  cloudwatch_log_group_arn      = module.baseline.cloudwatch_log_group_arn
  config_recorder_name          = module.baseline.config_recorder_name
  cost_anomaly_subscription_arn = module.baseline.cost_anomaly_subscription_arn
  access_logs_bucket_id         = module.baseline.access_logs_bucket_id

  # Three-tier resources
  three_tier_vpc_id           = module.three_tier.vpc_id
  ec2_security_group_id       = module.three_tier.ec2_security_group_id
  default_security_group_id   = module.three_tier.default_security_group_id
  launch_template_id          = module.three_tier.launch_template_id
  asg_name                    = module.three_tier.asg_name
  three_tier_rds_instance_id  = module.three_tier.rds_instance_id
  three_tier_rds_instance_arn = module.three_tier.rds_instance_arn
  alb_https_listener_arn      = module.three_tier.alb_https_listener_arn
  private_route_table_id      = module.three_tier.private_route_table_id
  nat_gateway_id              = module.three_tier.nat_gateway_id
  three_tier_alarm_names      = module.three_tier.alarm_names
  alb_security_group_id       = module.three_tier.alb_security_group_id
  rds_security_group_id       = module.three_tier.rds_security_group_id
  private_nacl_id             = module.three_tier.private_nacl_id
  vpc_cidr                    = var.vpc_cidr
  s3_assets_bucket_id         = module.three_tier.s3_assets_bucket_id
  s3_assets_bucket_arn        = module.three_tier.s3_assets_bucket_arn
  kms_storage_key_arn         = module.baseline.kms_storage_key_arn

  # Serverless resources
  cloudfront_distribution_id      = module.serverless.cloudfront_distribution_id
  cloudfront_distribution_arn     = module.serverless.cloudfront_distribution_arn
  api_gateway_rest_api_id         = module.serverless.api_gateway_rest_api_id
  api_gateway_rest_api_name       = module.serverless.api_gateway_rest_api_name
  api_gateway_stage_name          = module.serverless.api_gateway_stage_name
  apigw_log_group_arn             = module.serverless.apigw_log_group_arn
  serverless_lambda_function_name = module.serverless.lambda_function_name
  serverless_lambda_function_arn  = module.serverless.lambda_function_arn
  serverless_dynamodb_table_name  = module.serverless.dynamodb_table_name
  serverless_dynamodb_table_arn   = module.serverless.dynamodb_table_arn
  waf_web_acl_arn                 = module.serverless.waf_web_acl_arn
  waf_log_group_arn               = module.serverless.waf_log_group_arn

  # Event-driven resources
  sqs_queue_url  = module.event_driven.sqs_queue_url
  sqs_queue_arn  = module.event_driven.sqs_queue_arn
  sqs_queue_name = module.event_driven.sqs_queue_name
  sqs_dlq_arn    = module.event_driven.sqs_dlq_arn

  # Manual remediation resources (60-74)
  iam_demo_user_name           = module.baseline.iam_demo_user_name
  iam_demo_user_arn            = module.baseline.iam_demo_user_arn
  iam_demo_group_name          = module.baseline.iam_demo_group_name
  iam_demo_group_arn           = module.baseline.iam_demo_group_arn
  iam_notaction_policy_arn     = module.baseline.iam_notaction_policy_arn
  iam_notaction_policy_name    = module.baseline.iam_notaction_policy_name
  iam_cross_account_role_name  = module.baseline.iam_cross_account_role_name
  iam_cross_account_role_arn   = module.baseline.iam_cross_account_role_arn
  iam_dev_user_name            = module.baseline.iam_dev_user_name
  iam_dev_user_arn             = module.baseline.iam_dev_user_arn
  iam_permissions_boundary_arn = module.baseline.iam_permissions_boundary_arn
  iam_legacy_user_name         = module.baseline.iam_legacy_user_name
  iam_legacy_user_arn          = module.baseline.iam_legacy_user_arn
  rds_parameter_group_name     = module.three_tier.rds_parameter_group_name
  rds_event_subscription_name  = module.three_tier.rds_event_subscription_name
  rds_monitoring_role_arn      = module.three_tier.rds_monitoring_role_arn
  ec2_instance_profile_name    = module.three_tier.ec2_instance_profile_name
  ec2_role_name                = module.three_tier.ec2_role_name

  # New auto-remediation resources (81-94)
  event_processor_function_name = module.event_driven.event_processor_function_name
  event_processor_function_arn  = module.event_driven.event_processor_function_arn
  sns_delivery_logging_role_arn = module.baseline.sns_delivery_logging_role_arn
  access_logs_bucket_domain     = module.baseline.access_logs_bucket_domain

  # New resources (75-76, 95-99)
  s3_vpc_endpoint_id = module.three_tier.s3_vpc_endpoint_id
  kms_storage_key_id = module.baseline.kms_storage_key_id

  # S3 Object Lock / Replication resources (100-101)
  cloudtrail_replica_bucket_arn = module.baseline.cloudtrail_replica_bucket_arn
  replication_role_arn          = module.baseline.replication_role_arn
  replica_kms_key_arn           = module.baseline.replica_kms_key_arn

  # IAM access key resources (102-104)
  legacy_access_key_id        = module.baseline.legacy_access_key_id
  legacy_second_access_key_id = module.baseline.legacy_second_access_key_id

  # Secrets Manager (109)
  rds_master_user_secret_arn = module.three_tier.rds_master_user_secret_arn
}
