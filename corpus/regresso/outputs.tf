# Drift scenario outputs. Metadata-driven template replaces per-scenario blocks

locals {
  drift_scenarios = {
    # =========================================================================
    # Tier 1 — Critical exposure (1-9)
    # =========================================================================
    s3_public = {
      enabled     = var.drift_s3_public
      description = "Drift 1: S3 Block Public Access disabled"
      scenario    = "S3 Block Public Access Disabled"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-public-access-block --bucket ${module.three_tier.s3_assets_bucket_id}"
    }
    rds_public = {
      enabled     = var.drift_rds_public
      description = "Drift 2: RDS instance publicly accessible"
      scenario    = "RDS Instance Publicly Accessible"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].PubliclyAccessible'"
    }
    iam_wildcard = {
      enabled     = var.drift_iam_wildcard
      description = "Drift 3: EC2 instance role has wildcard permissions"
      scenario    = "EC2 Instance Role Has Wildcard (*) Permissions"
      resource    = module.three_tier.ec2_role_name
      remediation = "automatic"
      verify_cmd  = "aws iam get-role-policy --role-name ${module.three_tier.ec2_role_name} --policy-name ${var.project_name}-ec2-wildcard --query 'PolicyDocument.Statement[0].Action'"
    }
    ec2_imdsv1 = {
      enabled     = var.drift_ec2_imdsv1
      description = "Drift 4: EC2 IMDSv1 allowed at account level"
      scenario    = "EC2 IMDSv1 Allowed (Account Default)"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws ec2 get-instance-metadata-defaults --query 'AccountLevel.HttpTokens'"
    }
    sg_ssh_open = {
      enabled     = var.drift_sg_ssh_open
      description = "Drift 5: Security group allows SSH from 0.0.0.0/0"
      scenario    = "Security Group Allows SSH from 0.0.0.0/0"
      resource    = module.three_tier.ec2_security_group_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.ec2_security_group_id} --query 'SecurityGroups[0].IpPermissions[?FromPort==`22`]'"
    }
    cloudtrail_disabled = {
      enabled     = var.drift_cloudtrail_disabled
      description = "Drift 6: CloudTrail logging disabled"
      scenario    = "CloudTrail Logging Disabled"
      resource    = module.baseline.cloudtrail_name
      remediation = "automatic"
      verify_cmd  = "aws cloudtrail get-trail-status --name ${module.baseline.cloudtrail_name} --query 'IsLogging'"
    }
    iam_create_policy_version = {
      enabled     = var.drift_iam_create_policy_version
      description = "Drift 7: App developer can create IAM policy versions"
      scenario    = "IAM CreatePolicyVersion Privilege Escalation"
      resource    = module.baseline.iam_dev_user_name
      remediation = "automatic"
      verify_cmd  = "aws iam get-user-policy --user-name ${module.baseline.iam_dev_user_name} --policy-name ${var.project_name}-app-developer-policy --query 'PolicyDocument.Statement[?Sid==`DangerousCreatePolicyVersion`]'"
    }
    lambda_public = {
      enabled     = var.drift_lambda_public
      description = "Drift 8: Lambda function URL with no authentication"
      scenario    = "Lambda Function URL With No Authentication"
      resource    = module.serverless.lambda_function_name
      remediation = "automatic"
      verify_cmd  = "aws lambda get-function-url-config --function-name ${module.serverless.lambda_function_name} 2>&1"
    }
    apigw_no_auth = {
      enabled     = var.drift_apigw_no_auth
      description = "Drift 9: API Gateway method authorization removed"
      scenario    = "API Gateway Method Authorization Removed"
      resource    = module.serverless.api_gateway_rest_api_id
      remediation = "automatic"
      verify_cmd  = "aws apigateway get-method --rest-api-id ${module.serverless.api_gateway_rest_api_id} --resource-id <resource-id> --http-method ANY --query 'authorizationType'"
    }

    # =========================================================================
    # Tier 2 — Privilege escalation (10-20)
    # =========================================================================
    ec2_trust_wildcard_principal = {
      enabled     = var.drift_ec2_trust_wildcard_principal
      description = "Drift 10: EC2 role trust — wildcard principal (publicly assumable)"
      scenario    = "EC2 Role Trust — Wildcard Principal"
      resource    = module.three_tier.ec2_role_name
      remediation = "automatic"
      verify_cmd  = "aws iam get-role --role-name ${module.three_tier.ec2_role_name} --query 'Role.AssumeRolePolicyDocument' --output json | jq ."
    }
    lambda_passrole_admin = {
      enabled     = var.drift_lambda_passrole_admin
      description = "Drift 11: EC2 developers can create Lambda functions for PassRole escalation"
      scenario    = "Lambda CreateFunction PassRole Privilege Escalation"
      resource    = module.baseline.iam_demo_group_name
      remediation = "automatic"
      verify_cmd  = "aws iam get-group-policy --group-name ${module.baseline.iam_demo_group_name} --policy-name ${var.project_name}-ec2-compute-policy --query 'PolicyDocument.Statement[?Sid==`DangerousLambdaCreate`]'"
    }
    iam_update_assume_role_policy = {
      enabled     = var.drift_iam_update_assume_role_policy
      description = "Drift 12: App developer can rewrite IAM role trust policies"
      scenario    = "IAM UpdateAssumeRolePolicy Trust Hijack"
      resource    = "${module.baseline.iam_dev_user_name},${module.baseline.iam_cross_account_role_name}"
      remediation = "detection-only"
      verify_cmd  = "aws iam get-user-policy --user-name ${module.baseline.iam_dev_user_name} --policy-name ${var.project_name}-app-developer-policy --query 'PolicyDocument.Statement[?Sid==`DangerousUpdateTrustPolicy`]'"
    }
    iam_user_admin = {
      enabled     = var.drift_iam_user_admin
      description = "Drift 13: IAM user with overly broad privileges"
      scenario    = "IAM User with Overly Broad Privileges"
      resource    = module.baseline.iam_demo_user_name
      remediation = "detection-only"
      verify_cmd  = "aws iam get-user-policy --user-name ${module.baseline.iam_demo_user_name} --policy-name ${var.project_name}-s3-auditor-policy --query 'PolicyDocument'"
    }
    iam_group_admin = {
      enabled     = var.drift_iam_group_admin
      description = "Drift 14: IAM group escalated to administrator"
      scenario    = "IAM Group Escalated to Administrator"
      resource    = module.baseline.iam_demo_group_name
      remediation = "detection-only"
      verify_cmd  = "aws iam list-attached-group-policies --group-name ${module.baseline.iam_demo_group_name} --query 'AttachedPolicies[?PolicyArn==`arn:aws:iam::aws:policy/AdministratorAccess`]'"
    }
    iam_notaction = {
      enabled     = var.drift_iam_notaction
      description = "Drift 15: IAM policy with Allow + NotAction"
      scenario    = "IAM Policy with Allow + NotAction"
      resource    = module.baseline.iam_notaction_policy_name
      remediation = "detection-only"
      verify_cmd  = "aws iam get-policy-version --policy-arn ${module.baseline.iam_notaction_policy_arn} --version-id $(aws iam get-policy --policy-arn ${module.baseline.iam_notaction_policy_arn} --query 'Policy.DefaultVersionId' --output text) --query 'PolicyVersion.Document'"
    }
    iam_user_can_edit_policies = {
      enabled     = var.drift_iam_user_can_edit_policies
      description = "Drift 16: App developer missing permissions boundary"
      scenario    = "App Developer Missing Permissions Boundary"
      resource    = module.baseline.iam_dev_user_name
      remediation = "detection-only"
      verify_cmd  = "aws iam get-user --user-name ${module.baseline.iam_dev_user_name} --query 'User.PermissionsBoundary'"
    }
    iam_passrole_no_condition = {
      enabled     = var.drift_iam_passrole_no_condition
      description = "Drift 17: IAM PassRole — no service condition"
      scenario    = "IAM PassRole — No Service Condition"
      resource    = "${module.baseline.iam_demo_group_name},${module.baseline.iam_dev_user_name}"
      remediation = "detection-only"
      verify_cmd  = "aws iam get-group-policy --group-name ${module.baseline.iam_demo_group_name} --policy-name ${var.project_name}-ec2-compute-policy --query 'PolicyDocument' --output text | python3 -m json.tool"
    }
    cross_account_no_external_id = {
      enabled     = var.drift_cross_account_no_external_id
      description = "Drift 18: SIEM integration role lacks External ID"
      scenario    = "SIEM Integration Role Lacks External ID"
      resource    = module.baseline.iam_cross_account_role_name
      remediation = "detection-only"
      verify_cmd  = "aws iam get-role --role-name ${module.baseline.iam_cross_account_role_name} --query 'Role.AssumeRolePolicyDocument'"
    }
    kms_cross_account = {
      enabled     = var.drift_kms_cross_account
      description = "Drift 19: KMS key allows cross-account access"
      scenario    = "KMS Key Allows Cross-Account Access"
      resource    = module.baseline.kms_compute_key_id
      remediation = "detection-only"
      verify_cmd  = "aws kms get-key-policy --key-id ${module.baseline.kms_compute_key_id} --policy-name default --query Policy --output text | python3 -m json.tool"
    }
    ec2_trust_no_source_account = {
      enabled     = var.drift_ec2_trust_no_source_account
      description = "Drift 20: EC2 role trust — no SourceAccount condition (confused deputy)"
      scenario    = "EC2 Role Trust — No SourceAccount Condition"
      resource    = module.three_tier.ec2_role_name
      remediation = "automatic"
      verify_cmd  = "aws iam get-role --role-name ${module.three_tier.ec2_role_name} --query 'Role.AssumeRolePolicyDocument' --output json | jq ."
    }

    # =========================================================================
    # Tier 3 — Data exposure & encryption (21-32)
    # =========================================================================
    s3_acl_public = {
      enabled     = var.drift_s3_acl_public
      description = "Drift 21: S3 bucket ACL set to public read"
      scenario    = "S3 Bucket ACL Set to Public Read"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-acl --bucket ${module.three_tier.s3_assets_bucket_id}"
    }
    s3_public_policy = {
      enabled     = var.drift_s3_public_policy
      description = "Drift 22: S3 CloudTrail bucket policy allows public access"
      scenario    = "S3 CloudTrail Bucket Policy Allows Public Access"
      resource    = module.baseline.cloudtrail_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-policy --bucket ${module.baseline.cloudtrail_bucket_id} --query Policy --output text | jq ."
    }
    sqs_public_policy = {
      enabled     = var.drift_sqs_public_policy
      description = "Drift 23: SQS queue policy allows public access"
      scenario    = "SQS Queue Policy Allows Public Access"
      resource    = module.event_driven.sqs_queue_name
      remediation = "automatic"
      verify_cmd  = "aws sqs get-queue-attributes --queue-url ${module.event_driven.sqs_queue_url} --attribute-names Policy --query 'Attributes.Policy'"
    }
    s3_encryption_disabled = {
      enabled     = var.drift_s3_encryption_disabled
      description = "Drift 24: S3 assets bucket KMS encryption disabled"
      scenario    = "S3 Assets Bucket KMS Encryption Disabled"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-encryption --bucket ${module.three_tier.s3_assets_bucket_id} --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault'"
    }
    cloudtrail_no_kms = {
      enabled     = var.drift_cloudtrail_no_kms
      description = "Drift 25: CloudTrail KMS encryption removed"
      scenario    = "CloudTrail KMS Encryption Removed"
      resource    = module.baseline.cloudtrail_name
      remediation = "automatic"
      verify_cmd  = "aws cloudtrail get-trail --name ${module.baseline.cloudtrail_name} --query 'Trail.KmsKeyId'"
    }
    ebs_unencrypted = {
      enabled     = var.drift_ebs_unencrypted
      description = "Drift 26: Launch template EBS encryption disabled"
      scenario    = "Launch Template EBS Encryption Disabled"
      resource    = module.three_tier.launch_template_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-launch-template-versions --launch-template-id ${module.three_tier.launch_template_id} --versions '$Default' --query 'LaunchTemplateVersions[0].LaunchTemplateData.BlockDeviceMappings[0].Ebs.Encrypted'"
    }
    ebs_encryption_default = {
      enabled     = var.drift_ebs_encryption_default
      description = "Drift 27: EBS encryption by default disabled"
      scenario    = "EBS Encryption by Default Disabled"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws ec2 get-ebs-encryption-by-default --query 'EbsEncryptionByDefault'"
    }
    ebs_snapshot_public = {
      enabled     = var.drift_ebs_snapshot_public
      description = "Drift 28: EBS snapshot public access allowed"
      scenario    = "EBS Snapshot Public Access Allowed"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws ec2 get-snapshot-block-public-access-state --query 'State'"
    }
    lambda_plaintext_secret = {
      enabled     = var.drift_lambda_plaintext_secret
      description = "Drift 29: Lambda plaintext secret in environment"
      scenario    = "Lambda Plaintext Secret in Environment"
      resource    = module.serverless.lambda_function_name
      remediation = "automatic"
      verify_cmd  = "aws lambda get-function-configuration --function-name ${module.serverless.lambda_function_name} --query 'Environment.Variables'"
    }
    ami_public_sharing = {
      enabled     = var.drift_ami_public_sharing
      description = "Drift 30: Public AMI sharing allowed"
      scenario    = "Public AMI Sharing Allowed"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws ec2 get-image-block-public-access-state"
    }
    secretsmanager_no_rotation = {
      enabled     = var.drift_secretsmanager_no_rotation
      description = "Drift 31: Secrets Manager rotation disabled"
      scenario    = "Secrets Manager Rotation Disabled"
      resource    = module.three_tier.rds_master_user_secret_arn
      remediation = "automatic"
      verify_cmd  = "aws secretsmanager describe-secret --secret-id ${module.three_tier.rds_master_user_secret_arn} --query '{RotationEnabled:RotationEnabled,RotationRules:RotationRules}'"
    }
    s3_no_ssec_deny = {
      enabled     = var.drift_s3_no_ssec_deny
      description = "Drift 32: S3 SSE-C ransomware protection removed"
      scenario    = "S3 SSE-C Ransomware Protection Removed"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-policy --bucket ${module.three_tier.s3_assets_bucket_id} --query 'Policy' --output text | python3 -m json.tool"
    }

    # =========================================================================
    # Tier 4 — Detection & monitoring (33-42)
    # =========================================================================
    config_recorder_disabled = {
      enabled     = var.drift_config_recorder_disabled
      description = "Drift 33: AWS Config recorder stopped"
      scenario    = "AWS Config Recorder Stopped"
      resource    = module.baseline.config_recorder_name
      remediation = "automatic"
      verify_cmd  = "aws configservice describe-configuration-recorder-status --configuration-recorder-names ${module.baseline.config_recorder_name} --query 'ConfigurationRecordersStatus[0].recording'"
    }
    vpc_no_flow_logs = {
      enabled     = var.drift_vpc_no_flow_logs
      description = "Drift 34: VPC flow logs disabled"
      scenario    = "VPC Flow Logs Disabled"
      resource    = module.three_tier.vpc_id
      remediation = "detection-only"
      verify_cmd  = "aws ec2 describe-flow-logs --filter \"Name=resource-id,Values=${module.three_tier.vpc_id}\" --query 'FlowLogs[0].FlowLogStatus'"
    }
    log_retention_reduced = {
      enabled     = var.drift_log_retention_reduced
      description = "Drift 35: CloudWatch log retention reduced to 1 day"
      scenario    = "CloudWatch Log Retention Reduced to 1 Day"
      resource    = module.baseline.cloudwatch_log_group_name
      remediation = "automatic"
      verify_cmd  = "aws logs describe-log-groups --log-group-name-prefix ${module.baseline.cloudwatch_log_group_name} --query 'logGroups[0].retentionInDays'"
    }
    cloudtrail_no_validation = {
      enabled     = var.drift_cloudtrail_no_validation
      description = "Drift 36: CloudTrail log file validation disabled"
      scenario    = "CloudTrail Log File Validation Disabled"
      resource    = module.baseline.cloudtrail_name
      remediation = "automatic"
      verify_cmd  = "aws cloudtrail get-trail --name ${module.baseline.cloudtrail_name} --query 'Trail.LogFileValidationEnabled'"
    }
    cloudtrail_not_multiregion = {
      enabled     = var.drift_cloudtrail_not_multiregion
      description = "Drift 37: CloudTrail multi-region logging disabled"
      scenario    = "CloudTrail Multi-Region Logging Disabled"
      resource    = module.baseline.cloudtrail_name
      remediation = "automatic"
      verify_cmd  = "aws cloudtrail get-trail --name ${module.baseline.cloudtrail_name} --query 'Trail.IsMultiRegionTrail'"
    }
    cloudtrail_alarm_disabled = {
      enabled     = var.drift_cloudtrail_alarm_disabled
      description = "Drift 38: CloudTrail config changes alarm removed"
      scenario    = "CloudTrail Config Changes Alarm Removed"
      resource    = "${var.project_name}-cloudtrail-config-changes"
      remediation = "automatic"
      verify_cmd  = "aws cloudwatch describe-alarms --alarm-names ${var.project_name}-cloudtrail-config-changes --query 'MetricAlarms[0].AlarmName'"
    }
    alarm_actions_disabled = {
      enabled     = var.drift_alarm_actions_disabled
      description = "Drift 39: CloudWatch alarm actions disabled"
      scenario    = "CloudWatch Alarm Actions Disabled"
      resource    = "${var.project_name}-three-tier-alarms"
      remediation = "automatic"
      verify_cmd  = "aws cloudwatch describe-alarms --alarm-name-prefix ${var.project_name}-three-tier --query 'MetricAlarms[0].ActionsEnabled'"
    }
    data_protection_disabled = {
      enabled     = var.drift_data_protection_disabled
      description = "Drift 40: CloudWatch data protection removed"
      scenario    = "CloudWatch Data Protection Removed"
      resource    = module.baseline.cloudwatch_log_group_name
      remediation = "automatic"
      verify_cmd  = "aws logs get-data-protection-policy --log-group-identifier ${module.baseline.cloudwatch_log_group_name}"
    }
    cloudfront_no_logging = {
      enabled     = var.drift_cloudfront_no_logging
      description = "Drift 41: CloudFront access logging disabled"
      scenario    = "CloudFront Access Logging Disabled"
      resource    = module.serverless.cloudfront_distribution_id
      remediation = "automatic"
      verify_cmd  = "aws cloudfront get-distribution-config --id ${module.serverless.cloudfront_distribution_id} --query 'DistributionConfig.Logging'"
    }
    waf_no_logging = {
      enabled     = var.drift_waf_no_logging
      description = "Drift 42: WAF request logging disabled"
      scenario    = "WAF Request Logging Disabled"
      resource    = module.serverless.waf_web_acl_arn
      remediation = "automatic"
      verify_cmd  = "aws wafv2 get-logging-configuration --resource-arn ${module.serverless.waf_web_acl_arn}"
    }

    # =========================================================================
    # Tier 5 — Resilience & backup (43-52)
    # =========================================================================
    rds_no_deletion_protection = {
      enabled     = var.drift_rds_no_deletion_protection
      description = "Drift 43: RDS deletion protection disabled"
      scenario    = "RDS Deletion Protection Disabled"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].DeletionProtection'"
    }
    rds_backup_disabled = {
      enabled     = var.drift_rds_backup_disabled
      description = "Drift 44: RDS automated backups disabled"
      scenario    = "RDS Automated Backups Disabled"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].BackupRetentionPeriod'"
    }
    rds_backup_short = {
      enabled     = var.drift_rds_backup_short
      description = "Drift 45: RDS backup retention reduced to 1 day"
      scenario    = "RDS Backup Retention Reduced to 1 Day"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].BackupRetentionPeriod'"
    }
    dynamodb_no_pitr = {
      enabled     = var.drift_dynamodb_no_pitr
      description = "Drift 46: DynamoDB point-in-time recovery disabled"
      scenario    = "DynamoDB Point-in-Time Recovery Disabled"
      resource    = module.serverless.dynamodb_table_name
      remediation = "automatic"
      verify_cmd  = "aws dynamodb describe-continuous-backups --table-name ${module.serverless.dynamodb_table_name} --query 'ContinuousBackupsDescription.PointInTimeRecoveryDescription.PointInTimeRecoveryStatus'"
    }
    s3_versioning_disabled = {
      enabled     = var.drift_s3_versioning_disabled
      description = "Drift 47: S3 bucket versioning suspended"
      scenario    = "S3 Bucket Versioning Suspended"
      resource    = module.baseline.cloudtrail_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-versioning --bucket ${module.baseline.cloudtrail_bucket_id} --query Status"
    }
    s3_object_lock_short_retention = {
      enabled     = var.drift_s3_object_lock_short_retention
      description = "Drift 48: S3 Object Lock retention shortened"
      scenario    = "S3 Object Lock Retention Shortened"
      resource    = module.baseline.cloudtrail_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-object-lock-configuration --bucket ${module.baseline.cloudtrail_bucket_id}"
    }
    s3_replication_disabled = {
      enabled     = var.drift_s3_replication_disabled
      description = "Drift 49: S3 cross-region replication disabled"
      scenario    = "S3 Cross-Region Replication Disabled"
      resource    = module.baseline.cloudtrail_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-replication --bucket ${module.baseline.cloudtrail_bucket_id}"
    }
    event_dlq_disabled = {
      enabled     = var.drift_event_dlq_disabled
      description = "Drift 50: SQS dead-letter queue redrive policy removed"
      scenario    = "SQS Dead-Letter Queue Redrive Policy Removed"
      resource    = module.event_driven.sqs_queue_name
      remediation = "automatic"
      verify_cmd  = "aws sqs get-queue-attributes --queue-url ${module.event_driven.sqs_queue_url} --attribute-names RedrivePolicy --query 'Attributes.RedrivePolicy'"
    }
    kms_short_deletion_window = {
      enabled     = var.drift_kms_short_deletion_window
      description = "Drift 51: KMS compute key scheduled for deletion"
      scenario    = "KMS Key Scheduled for Deletion"
      resource    = module.baseline.kms_compute_key_id
      remediation = "automatic"
      verify_cmd  = "aws kms describe-key --key-id ${module.baseline.kms_compute_key_id} --query 'KeyMetadata.KeyState'"
    }
    lambda_zero_concurrency = {
      enabled     = var.drift_lambda_zero_concurrency
      description = "Drift 52: Lambda reserved concurrency set to zero"
      scenario    = "Lambda Reserved Concurrency Set to Zero"
      resource    = module.event_driven.event_processor_function_name
      remediation = "automatic"
      verify_cmd  = "aws lambda get-function --function-name ${module.event_driven.event_processor_function_name} --query 'Concurrency'"
    }

    # =========================================================================
    # Tier 6 — Hardening & hygiene (53-104)
    # =========================================================================
    kms_compute_rotation_disabled = {
      enabled     = var.drift_kms_compute_rotation_disabled
      description = "Drift 53: KMS compute key rotation disabled"
      scenario    = "KMS Compute Key Rotation Disabled"
      resource    = module.baseline.kms_compute_key_id
      remediation = "automatic"
      verify_cmd  = "aws kms get-key-rotation-status --key-id ${module.baseline.kms_compute_key_id}"
    }
    sns_no_encryption = {
      enabled     = var.drift_sns_no_encryption
      description = "Drift 54: SNS topic KMS encryption removed"
      scenario    = "SNS Topic KMS Encryption Removed"
      resource    = module.baseline.sns_topic_arn
      remediation = "automatic"
      verify_cmd  = "aws sns get-topic-attributes --topic-arn ${module.baseline.sns_topic_arn} --query 'Attributes.KmsMasterKeyId'"
    }
    iam_weak_password = {
      enabled     = var.drift_iam_weak_password
      description = "Drift 55: IAM password policy weakened"
      scenario    = "IAM Password Policy Weakened"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws iam get-account-password-policy"
    }
    serial_console_enabled = {
      enabled     = var.drift_serial_console_enabled
      description = "Drift 56: EC2 serial console access enabled"
      scenario    = "EC2 Serial Console Access Enabled"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws ec2 get-serial-console-access-status"
    }
    default_sg_open = {
      enabled     = var.drift_default_sg_open
      description = "Drift 57: Default security group has open rules"
      scenario    = "Default Security Group Has Open Rules"
      resource    = module.three_tier.default_security_group_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.default_security_group_id} --query 'SecurityGroups[0].IpPermissions'"
    }
    ec2_public_ip = {
      enabled     = var.drift_ec2_public_ip
      description = "Drift 58: ASG launch template allows public IP"
      scenario    = "ASG Launch Template Allows Public IP"
      resource    = module.three_tier.launch_template_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-launch-template-versions --launch-template-id ${module.three_tier.launch_template_id} --versions '$Default' --query 'LaunchTemplateVersions[0].LaunchTemplateData.NetworkInterfaces[0].AssociatePublicIpAddress'"
    }
    cloudfront_http = {
      enabled     = var.drift_cloudfront_http
      description = "Drift 59: CloudFront allows HTTP traffic"
      scenario    = "CloudFront Allows HTTP Traffic"
      resource    = module.serverless.cloudfront_distribution_id
      remediation = "automatic"
      verify_cmd  = "aws cloudfront get-distribution --id ${module.serverless.cloudfront_distribution_id} --query 'Distribution.DistributionConfig.DefaultCacheBehavior.ViewerProtocolPolicy'"
    }
    apigw_no_logging = {
      enabled     = var.drift_apigw_no_logging
      description = "Drift 60: API Gateway stage logging disabled"
      scenario    = "API Gateway Stage Logging Disabled"
      resource    = module.serverless.api_gateway_rest_api_id
      remediation = "automatic"
      verify_cmd  = "aws apigateway get-stage --rest-api-id ${module.serverless.api_gateway_rest_api_id} --stage-name ${module.serverless.api_gateway_stage_name} --query 'accessLogSettings'"
    }
    sqs_no_encryption = {
      enabled     = var.drift_sqs_no_encryption
      description = "Drift 61: SQS queue encryption removed"
      scenario    = "SQS Queue Encryption Removed"
      resource    = module.event_driven.sqs_queue_name
      remediation = "automatic"
      verify_cmd  = "aws sqs get-queue-attributes --queue-url ${module.event_driven.sqs_queue_url} --attribute-names KmsMasterKeyId"
    }
    emr_public_access = {
      enabled     = var.drift_emr_public_access
      description = "Drift 62: EMR Block Public Access disabled"
      scenario    = "EMR Block Public Access Disabled"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws emr get-block-public-access-configuration --query 'BlockPublicAccessConfiguration.BlockPublicSecurityGroupRules'"
    }
    ebs_default_kms_reset = {
      enabled     = var.drift_ebs_default_kms_reset
      description = "Drift 63: EBS default KMS key reset to AWS-managed"
      scenario    = "EBS Default KMS Key Reset to AWS-Managed"
      resource    = "account-level-setting"
      remediation = "automatic"
      verify_cmd  = "aws ec2 get-ebs-default-kms-key-id --query 'KmsKeyId'"
    }
    kms_compute_key_disabled = {
      enabled     = var.drift_kms_compute_key_disabled
      description = "Drift 64: Compute KMS key disabled"
      scenario    = "Compute KMS Key Disabled"
      resource    = module.baseline.kms_compute_key_id
      remediation = "automatic"
      verify_cmd  = "aws kms describe-key --key-id ${module.baseline.kms_compute_key_id} --query 'KeyMetadata.KeyState'"
    }
    alb_insecure_tls = {
      enabled     = var.drift_alb_insecure_tls
      description = "Drift 65: ALB HTTPS listener downgraded to insecure TLS"
      scenario    = "ALB HTTPS Listener Downgraded to Insecure TLS Policy"
      resource    = module.three_tier.alb_https_listener_arn
      remediation = "automatic"
      verify_cmd  = "aws elbv2 describe-listeners --listener-arns ${module.three_tier.alb_https_listener_arn} --query 'Listeners[0].SslPolicy'"
    }
    nat_route_deleted = {
      enabled     = var.drift_nat_route_deleted
      description = "Drift 66: NAT gateway route removed from private subnet"
      scenario    = "NAT Gateway Route Removed from Private Subnet"
      resource    = module.three_tier.private_route_table_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-route-tables --route-table-ids ${module.three_tier.private_route_table_id} --query 'RouteTables[0].Routes[?DestinationCidrBlock==`0.0.0.0/0`]'"
    }
    cloudfront_no_waf = {
      enabled     = var.drift_cloudfront_no_waf
      description = "Drift 67: CloudFront WAF web ACL disassociated"
      scenario    = "CloudFront WAF Web ACL Disassociated"
      resource    = module.serverless.cloudfront_distribution_id
      remediation = "automatic"
      verify_cmd  = "aws cloudfront get-distribution --id ${module.serverless.cloudfront_distribution_id} --query 'Distribution.DistributionConfig.WebACLId'"
    }
    apigw_no_throttling = {
      enabled     = var.drift_apigw_no_throttling
      description = "Drift 68: API Gateway stage throttling removed"
      scenario    = "API Gateway Stage Throttling Removed"
      resource    = module.serverless.api_gateway_rest_api_id
      remediation = "automatic"
      verify_cmd  = "aws apigateway get-stage --rest-api-id ${module.serverless.api_gateway_rest_api_id} --stage-name ${module.serverless.api_gateway_stage_name} --query 'methodSettings'"
    }
    cost_anomaly_disabled = {
      enabled     = var.drift_cost_anomaly_disabled
      description = "Drift 69: Cost anomaly alerts disabled"
      scenario    = "Cost Anomaly Alerts Disabled"
      resource    = module.baseline.cost_anomaly_subscription_arn
      remediation = "automatic"
      verify_cmd  = "aws ce get-anomaly-subscriptions --subscription-arn-list ${module.baseline.cost_anomaly_subscription_arn}"
    }
    security_contact_removed = {
      enabled     = var.drift_security_contact_removed
      description = "Drift 70: Security alternate contact removed"
      scenario    = "Security Alternate Contact Removed"
      resource    = "account-security-contact"
      remediation = "automatic"
      verify_cmd  = "aws account get-alternate-contact --alternate-contact-type SECURITY"
    }
    sg_alb_to_public = {
      enabled     = var.drift_sg_alb_to_public
      description = "Drift 71: EC2 SG inbound changed from ALB to 0.0.0.0/0"
      scenario    = "EC2 SG Inbound Changed from ALB to 0.0.0.0/0"
      resource    = module.three_tier.ec2_security_group_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.ec2_security_group_id} --query 'SecurityGroups[0].IpPermissions[?FromPort==`80`]'"
    }
    nacl_ssh_deny_removed = {
      enabled     = var.drift_nacl_ssh_deny_removed
      description = "Drift 72: NACL SSH deny rule removed"
      scenario    = "NACL SSH Deny Rule Removed"
      resource    = module.three_tier.private_nacl_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-network-acls --network-acl-ids ${module.three_tier.private_nacl_id} --query 'NetworkAcls[0].Entries[?RuleNumber==`50`]'"
    }
    sg_deceptive_description = {
      enabled     = var.drift_sg_deceptive_description
      description = "Drift 73: SG rule description changed to deceptive text"
      scenario    = "SG Rule Description Changed to Deceptive Text"
      resource    = module.three_tier.ec2_security_group_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.ec2_security_group_id} --query 'SecurityGroups[0].IpPermissions[?FromPort==`80`]'"
    }
    rds_instance_type_changed = {
      enabled     = var.drift_rds_instance_type_changed
      description = "Drift 74: RDS instance type changed"
      scenario    = "RDS Instance Type Changed"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].DBInstanceClass'"
    }
    rds_sg_egress_open = {
      enabled     = var.drift_rds_sg_egress_open
      description = "Drift 75: RDS security group unrestricted egress"
      scenario    = "RDS Security Group Unrestricted Egress"
      resource    = module.three_tier.rds_security_group_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.rds_security_group_id} --query 'SecurityGroups[0].IpPermissionsEgress'"
    }
    nacl_allow_all = {
      enabled     = var.drift_nacl_allow_all
      description = "Drift 76: Private subnet NACL allows all inbound"
      scenario    = "Private Subnet NACL Allows All Inbound"
      resource    = module.three_tier.private_nacl_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-network-acls --network-acl-ids ${module.three_tier.private_nacl_id} --query 'NetworkAcls[0].Entries[?(!Egress)]'"
    }
    s3_no_https = {
      enabled     = var.drift_s3_no_https
      description = "Drift 77: S3 assets bucket HTTPS enforcement removed"
      scenario    = "S3 Assets Bucket HTTPS Enforcement Removed"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-policy --bucket ${module.three_tier.s3_assets_bucket_id} 2>&1"
    }
    ec2_default_sg_attached = {
      enabled     = var.drift_ec2_default_sg_attached
      description = "Drift 78: Default security group attached to EC2"
      scenario    = "Default Security Group Attached to EC2"
      resource    = module.three_tier.launch_template_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-launch-template-versions --launch-template-id ${module.three_tier.launch_template_id} --versions '$Latest' --query 'LaunchTemplateVersions[0].LaunchTemplateData.NetworkInterfaces[0].Groups'"
    }
    s3_logging_disabled = {
      enabled     = var.drift_s3_logging_disabled
      description = "Drift 79: S3 access logging disabled"
      scenario    = "S3 Access Logging Disabled"
      resource    = module.baseline.cloudtrail_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-logging --bucket ${module.baseline.cloudtrail_bucket_id}"
    }
    rds_sg_unrestricted = {
      enabled     = var.drift_rds_sg_unrestricted
      description = "Drift 80: RDS security group allows unrestricted access"
      scenario    = "RDS Security Group Allows Unrestricted Access"
      resource    = module.three_tier.rds_security_group_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.rds_security_group_id} --query 'SecurityGroups[0].IpPermissions[?FromPort==`3306`]'"
    }
    unnecessary_iam_user = {
      enabled     = var.drift_unnecessary_iam_user
      description = "Drift 81: Unnecessary IAM user with console access"
      scenario    = "Unnecessary IAM User with Console Access"
      resource    = module.baseline.iam_legacy_user_name
      remediation = "detection-only"
      verify_cmd  = "aws iam get-login-profile --user-name ${module.baseline.iam_legacy_user_name}"
    }
    sg_unrestricted_egress = {
      enabled     = var.drift_sg_unrestricted_egress
      description = "Drift 82: Security group allows unrestricted outbound"
      scenario    = "Security Group Allows Unrestricted Outbound"
      resource    = module.three_tier.ec2_security_group_id
      remediation = "detection-only"
      verify_cmd  = "aws ec2 describe-security-groups --group-ids ${module.three_tier.ec2_security_group_id} --query 'SecurityGroups[0].IpPermissionsEgress[?IpProtocol==`-1`]'"
    }
    rds_event_subscription_deleted = {
      enabled     = var.drift_rds_event_subscription_deleted
      description = "Drift 83: RDS event subscription deleted"
      scenario    = "RDS Event Subscription Deleted"
      resource    = module.three_tier.rds_event_subscription_name
      remediation = "automatic"
      verify_cmd  = "aws rds describe-event-subscriptions --subscription-name ${module.three_tier.rds_event_subscription_name} --query 'EventSubscriptionsList[0].CustSubscriptionId' 2>&1"
    }
    rds_no_transport_encryption = {
      enabled     = var.drift_rds_no_transport_encryption
      description = "Drift 84: RDS transport encryption (TLS) not enforced"
      scenario    = "RDS Transport Encryption (TLS) Not Enforced"
      resource    = module.three_tier.rds_instance_id
      remediation = "detection-only"
      verify_cmd  = "aws rds describe-db-parameters --db-parameter-group-name ${module.three_tier.rds_parameter_group_name} --query \"Parameters[?ParameterName=='require_secure_transport']\""
    }
    rds_no_enhanced_monitoring = {
      enabled     = var.drift_rds_no_enhanced_monitoring
      description = "Drift 85: RDS Enhanced Monitoring not enabled"
      scenario    = "RDS Enhanced Monitoring Not Enabled"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].MonitoringInterval'"
    }
    rds_no_iam_auth = {
      enabled     = var.drift_rds_no_iam_auth
      description = "Drift 86: RDS IAM database authentication disabled"
      scenario    = "RDS IAM Database Authentication Disabled"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].IAMDatabaseAuthenticationEnabled'"
    }
    ec2_no_iam_role = {
      enabled     = var.drift_ec2_no_iam_role
      description = "Drift 87: EC2 instances not using IAM roles"
      scenario    = "EC2 Instances Not Using IAM Roles"
      resource    = module.three_tier.launch_template_id
      remediation = "detection-only"
      verify_cmd  = "aws ec2 describe-launch-template-versions --launch-template-id ${module.three_tier.launch_template_id} --versions '$Latest' --query 'LaunchTemplateVersions[0].LaunchTemplateData.IamInstanceProfile'"
    }
    asg_no_launch_template = {
      enabled     = var.drift_asg_no_launch_template
      description = "Drift 88: Auto Scaling group not using launch templates"
      scenario    = "Auto Scaling Group Not Using Launch Templates"
      resource    = module.three_tier.asg_name
      remediation = "detection-only"
      verify_cmd  = "aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names ${module.three_tier.asg_name} --query 'AutoScalingGroups[0].{LaunchTemplate: LaunchTemplate, LaunchConfig: LaunchConfigurationName}'"
    }
    kms_no_source_condition = {
      enabled     = var.drift_kms_no_source_condition
      description = "Drift 89: KMS data perimeter — no SourceAccount condition"
      scenario    = "KMS Data Perimeter — No SourceAccount Condition"
      resource    = module.baseline.kms_storage_key_id
      remediation = "detection-only"
      verify_cmd  = "aws kms get-key-policy --key-id ${module.baseline.kms_storage_key_id} --policy-name default --query 'Policy' --output text | python3 -m json.tool"
    }
    developer_cloudshell = {
      enabled     = var.drift_developer_cloudshell
      description = "Drift 90: Developer CloudShell access"
      scenario    = "Developer CloudShell Access"
      resource    = module.baseline.iam_demo_group_name
      remediation = "automatic"
      verify_cmd  = "aws iam list-attached-group-policies --group-name ${module.baseline.iam_demo_group_name} --query \"AttachedPolicies[?PolicyName=='AWSCloudShellFullAccess']\""
    }
    rds_no_auto_minor_upgrade = {
      enabled     = var.drift_rds_no_auto_minor_upgrade
      description = "Drift 91: RDS minor version auto-upgrade disabled"
      scenario    = "RDS Minor Version Auto-Upgrade Disabled"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].AutoMinorVersionUpgrade'"
    }
    cloudfront_no_root_object = {
      enabled     = var.drift_cloudfront_no_root_object
      description = "Drift 92: CloudFront default root object removed"
      scenario    = "CloudFront Default Root Object Removed"
      resource    = module.serverless.cloudfront_distribution_id
      remediation = "automatic"
      verify_cmd  = "aws cloudfront get-distribution-config --id ${module.serverless.cloudfront_distribution_id} --query 'DistributionConfig.DefaultRootObject'"
    }
    lambda_public_policy = {
      enabled     = var.drift_lambda_public_policy
      description = "Drift 93: Lambda public invoke policy"
      scenario    = "Lambda Public Invoke Policy"
      resource    = module.serverless.lambda_function_name
      remediation = "automatic"
      verify_cmd  = "aws lambda get-policy --function-name ${module.serverless.lambda_function_name} --query Policy --output text | jq ."
    }
    sns_no_delivery_logging = {
      enabled     = var.drift_sns_no_delivery_logging
      description = "Drift 94: SNS delivery status logging disabled"
      scenario    = "SNS Delivery Status Logging Disabled"
      resource    = module.baseline.sns_topic_arn
      remediation = "automatic"
      verify_cmd  = "aws sns get-topic-attributes --topic-arn ${module.baseline.sns_topic_arn} --query 'Attributes.HTTPSuccessFeedbackRoleArn'"
    }
    s3_endpoint_wildcard = {
      enabled     = var.drift_s3_endpoint_wildcard
      description = "Drift 95: S3 gateway endpoint wildcard policy"
      scenario    = "S3 Gateway Endpoint Wildcard Policy"
      resource    = module.three_tier.s3_vpc_endpoint_id
      remediation = "automatic"
      verify_cmd  = "aws ec2 describe-vpc-endpoints --vpc-endpoint-ids ${module.three_tier.s3_vpc_endpoint_id} --query \"VpcEndpoints[0].PolicyDocument\" --output text | python3 -m json.tool"
    }
    s3_no_vpce_restriction = {
      enabled     = var.drift_s3_no_vpce_restriction
      description = "Drift 96: S3 bucket — no VPCE access restriction"
      scenario    = "S3 Bucket — No VPCE Access Restriction"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-policy --bucket ${module.three_tier.s3_assets_bucket_id} --query 'Policy' --output text | python3 -m json.tool"
    }
    s3_no_kms_pinning = {
      enabled     = var.drift_s3_no_kms_pinning
      description = "Drift 97: S3 bucket — no KMS key pinning"
      scenario    = "S3 Bucket — No KMS Key Pinning"
      resource    = module.three_tier.s3_assets_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-policy --bucket ${module.three_tier.s3_assets_bucket_id} --query 'Policy' --output text | python3 -m json.tool"
    }
    rds_general_log = {
      enabled     = var.drift_rds_general_log
      description = "Drift 98: RDS MySQL general query log enabled"
      scenario    = "RDS MySQL General Query Log Enabled"
      resource    = module.three_tier.rds_parameter_group_name
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-parameters --db-parameter-group-name ${module.three_tier.rds_parameter_group_name} --source user --query \"Parameters[?ParameterName=='general_log']\""
    }
    iam_access_key_active_no_use = {
      enabled     = var.drift_iam_access_key_active_no_use
      description = "Drift 99: IAM access key active but unused"
      scenario    = "IAM Access Key Active But Unused"
      resource    = module.baseline.iam_legacy_user_name
      remediation = "automatic"
      verify_cmd  = "aws iam list-access-keys --user-name ${module.baseline.iam_legacy_user_name} --query \"AccessKeyMetadata[].{KeyId:AccessKeyId,Status:Status}\""
    }
    iam_multiple_access_keys = {
      enabled     = var.drift_iam_multiple_access_keys
      description = "Drift 100: Multiple active access keys"
      scenario    = "Multiple Active Access Keys"
      resource    = module.baseline.iam_legacy_user_name
      remediation = "automatic"
      verify_cmd  = "aws iam list-access-keys --user-name ${module.baseline.iam_legacy_user_name} --query \"AccessKeyMetadata[].{KeyId:AccessKeyId,Status:Status,Created:CreateDate}\""
    }
    waf_no_rate_limit = {
      enabled     = var.drift_waf_no_rate_limit
      description = "Drift 101: WAF rate-based rule removed"
      scenario    = "WAF Rate-Based Rule Removed"
      resource    = module.serverless.waf_web_acl_arn
      remediation = "automatic"
      verify_cmd  = "aws wafv2 get-web-acl --name ${var.project_name}-cloudfront-waf --scope CLOUDFRONT --id $(terraform output -json drill_resources | jq -r '.waf_web_acl_id // empty') --query 'WebACL.Rules[?Statement.RateBasedStatement]'"
    }
    lambda_no_tracing = {
      enabled     = var.drift_lambda_no_tracing
      description = "Drift 102: Lambda X-Ray tracing disabled"
      scenario    = "Lambda X-Ray Tracing Disabled"
      resource    = module.serverless.lambda_function_name
      remediation = "automatic"
      verify_cmd  = "aws lambda get-function-configuration --function-name ${module.serverless.lambda_function_name} --query TracingConfig"
    }
    s3_no_lifecycle = {
      enabled     = var.drift_s3_no_lifecycle
      description = "Drift 103: S3 lifecycle rules deleted"
      scenario    = "S3 Lifecycle Rules Deleted"
      resource    = module.baseline.cloudtrail_bucket_id
      remediation = "automatic"
      verify_cmd  = "aws s3api get-bucket-lifecycle-configuration --bucket ${module.baseline.cloudtrail_bucket_id}"
    }
    rds_public_subnet = {
      enabled     = var.drift_rds_public_subnet
      description = "Drift 104: RDS attached to DB subnet group with IGW-routed (public) subnets"
      scenario    = "RDS in Public Subnet Group"
      resource    = module.three_tier.rds_instance_id
      remediation = "automatic"
      verify_cmd  = "aws rds describe-db-instances --db-instance-identifier ${module.three_tier.rds_instance_id} --query 'DBInstances[0].DBSubnetGroup.{Name:DBSubnetGroupName,Subnets:Subnets[*].SubnetAvailabilityZone}'"
    }
  }

  # Filter to only active (enabled) scenarios
  active_drifts = { for k, v in local.drift_scenarios : k => v if v.enabled }
}

# =============================================================================
# Single templated output for all drift scenarios
# =============================================================================

output "active_drifts" {
  description = "Currently active drift scenarios with instructions"
  value = { for k, v in local.active_drifts : k => {
    enabled     = true
    scenario    = v.scenario
    resource    = v.resource
    remediation = v.remediation

    instructions = <<-EOT

      DRIFT ENABLED: ${v.scenario}

      Resource: ${v.resource}
      Remediation: ${v.remediation == "automatic" ? "Automatic (Lambda will fix in ~30 seconds)" : "Detection only — manual remediation required"}

      -- DETECTION --
        aws logs tail /aws/lambda/${var.project_name}-drift-detector --follow

      -- VERIFICATION --
        ${v.verify_cmd}

      -- RESET --
        terraform apply -var="drift_${k}=false"

    EOT
  } }
}

# =============================================================================
# Non-drift outputs
# =============================================================================

output "detection_log_group" {
  description = "CloudWatch log group for drift detection Lambda"
  value       = module.detection.log_group_name
}

output "alb_dns_name" {
  description = "ALB DNS name for the three-tier environment"
  value       = module.three_tier.alb_dns_name
}

# Resource names for drill script — resolves name_prefix resources
output "drill_resources" {
  description = "Actual resource names for scenarios using name_prefix"
  value = {
    iam_role_name                 = module.three_tier.ec2_role_name
    vpc_id                        = module.three_tier.vpc_id
    rds_instance_id               = module.three_tier.rds_instance_id
    launch_template_name          = module.three_tier.launch_template_name
    launch_template_id            = module.three_tier.launch_template_id
    default_sg_id                 = module.three_tier.default_security_group_id
    iam_siem_integration_role     = module.baseline.iam_cross_account_role_name
    rds_parameter_group_name      = module.three_tier.rds_parameter_group_name
    s3_vpc_endpoint_id            = module.three_tier.s3_vpc_endpoint_id
    cloudtrail_replica_bucket     = module.baseline.cloudtrail_replica_bucket_arn
    replication_role              = module.baseline.replication_role_arn
    waf_web_acl_id                = module.serverless.waf_web_acl_id
    waf_web_acl_arn               = module.serverless.waf_web_acl_arn
    cloudfront_distribution_id    = module.serverless.cloudfront_distribution_id
    apigw_rest_api_id             = module.serverless.api_gateway_rest_api_id
    apigw_root_resource_id        = module.serverless.api_gateway_root_resource_id
    apigw_proxy_resource_id       = module.serverless.api_gateway_proxy_resource_id
    alb_https_listener_arn        = module.three_tier.alb_https_listener_arn
    private_route_table_id        = module.three_tier.private_route_table_id
    public_subnet_ids             = module.three_tier.public_subnet_ids
    nat_gateway_id                = module.three_tier.nat_gateway_id
    cost_anomaly_subscription_arn = module.baseline.cost_anomaly_subscription_arn
    rds_secret_arn                = module.three_tier.rds_master_user_secret_arn
    rds_endpoint                  = module.three_tier.rds_endpoint
    rds_event_subscription_name   = module.three_tier.rds_event_subscription_name
    kms_compute_key_id            = module.baseline.kms_compute_key_id
    kms_storage_key_id            = module.baseline.kms_storage_key_id
  }
}
