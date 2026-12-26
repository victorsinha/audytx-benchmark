# Drift detector Lambda — single function with 41 handlers

data "archive_file" "drift_detector" {
  type        = "zip"
  source_file = "${path.module}/../../lambda/drift-detector/index.py"
  output_path = "${path.module}/../../lambda/drift-detector/index.zip"
}

resource "aws_cloudwatch_log_group" "drift_detector" {
  name              = "/aws/lambda/${var.project_name}-drift-detector"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-drift-detector-logs"
  }
}

resource "aws_iam_role" "drift_detector" {
  name_prefix = "${var.project_name}-detector-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })

  tags = {
    Name = "${var.project_name}-drift-detector-role"
  }
}

# =============================================================================
# Remediation permissions — split by module for auditability
# All policies are customer-managed for versioning, auditability, and to avoid
# the 10KB combined inline policy limit on IAM roles.
# =============================================================================

# CloudWatch Logs permissions
resource "aws_iam_policy" "detector_logs" {
  name_prefix = "${var.project_name}-detector-logs-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "${aws_cloudwatch_log_group.drift_detector.arn}:*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "detector_logs" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_logs.arn
}

# Shared permissions used across multiple drift scenarios
resource "aws_iam_policy" "detector_shared" {
  name_prefix = "${var.project_name}-detector-shared-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ResourceTagging"
        Effect = "Allow"
        Action = [
          "ec2:DescribeTags",
          "tag:GetResources"
        ]
        Resource = "*"
      },
      {
        Sid    = "EC2Describe"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeVolumes",
          "ec2:DescribeLaunchTemplateVersions"
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchLogsDescribe"
        Effect = "Allow"
        Action = [
          "logs:DescribeLogGroups"
        ]
        Resource = "*"
      },
      {
        Sid      = "DLQPublish"
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = aws_sns_topic.drift_detector_dlq.arn
      },
      {
        Sid      = "SSMConfigRead"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = aws_ssm_parameter.drift_detector_config.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_shared" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_shared.arn
}

# Baseline module remediation (drifts 1-10, 26-31, 36-37, 39-41, 55, 57-59, 76, 85, 89, 96-100, 108-112)
resource "aws_iam_policy" "detector_baseline" {
  name_prefix = "${var.project_name}-detector-baseline-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "S3Remediation"
        Effect = "Allow"
        Action = [
          "s3:PutPublicAccessBlock",
          "s3:GetPublicAccessBlock",
          "s3:PutBucketPublicAccessBlock",
          "s3:GetBucketPublicAccessBlock",
          "s3:PutBucketVersioning",
          "s3:GetBucketVersioning",
          "s3:PutBucketLogging",
          "s3:GetBucketLogging",
          "s3:PutBucketObjectLockConfiguration",
          "s3:GetBucketObjectLockConfiguration",
          "s3:PutReplicationConfiguration",
          "s3:GetReplicationConfiguration",
          "s3:PutLifecycleConfiguration",
          "s3:GetLifecycleConfiguration"
        ]
        Resource = [var.s3_bucket_arn, var.access_logs_bucket_arn]
      },
      {
        Sid    = "CloudTrailRemediation"
        Effect = "Allow"
        Action = [
          "cloudtrail:StartLogging",
          "cloudtrail:GetTrailStatus",
          "cloudtrail:UpdateTrail",
          "cloudtrail:GetTrail"
        ]
        Resource = var.cloudtrail_arn
      },
      {
        Sid    = "KMSRemediation"
        Effect = "Allow"
        Action = [
          "kms:EnableKeyRotation",
          "kms:GetKeyRotationStatus",
          "kms:EnableKey",
          "kms:DescribeKey",
          "kms:CancelKeyDeletion",
          "kms:ScheduleKeyDeletion"
        ]
        Resource = var.kms_key_arn
      },
      {
        Sid    = "IAMRoleRemediation"
        Effect = "Allow"
        Action = [
          "iam:PutRolePolicy",
          "iam:GetRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:UpdateAssumeRolePolicy"
        ]
        Resource = var.iam_role_arn
      },
      {
        # Account-level actions — Resource = "*" is unavoidable
        Sid    = "IAMPasswordPolicyRemediation"
        Effect = "Allow"
        Action = [
          "iam:UpdateAccountPasswordPolicy",
          "iam:GetAccountPasswordPolicy"
        ]
        Resource = "*"
      },
      {
        # Drift 76: CloudShell policy on IAM group
        Sid    = "IAMGroupPolicyRemediation"
        Effect = "Allow"
        Action = [
          "iam:DetachGroupPolicy",
          "iam:ListAttachedGroupPolicies"
        ]
        Resource = var.iam_demo_group_arn
      },
      {
        # Drifts 102-104: IAM access key detection and remediation
        Sid    = "IAMAccessKeyRemediation"
        Effect = "Allow"
        Action = [
          "iam:ListAccessKeys",
          "iam:GetAccessKeyLastUsed",
          "iam:UpdateAccessKey"
        ]
        Resource = var.iam_legacy_user_arn
      },
      {
        Sid    = "SNSRemediation"
        Effect = "Allow"
        Action = [
          "sns:SetTopicAttributes",
          "sns:GetTopicAttributes",
          "sns:Publish"
        ]
        Resource = var.sns_topic_arn
      },
      {
        Sid      = "SNSPassRole"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = var.sns_delivery_logging_role_arn
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "sns.amazonaws.com"
          }
        }
      },
      {
        Sid    = "CloudWatchLogsRemediation"
        Effect = "Allow"
        Action = [
          "logs:PutRetentionPolicy",
          "logs:PutDataProtectionPolicy",
          "logs:GetDataProtectionPolicy"
        ]
        Resource = [
          var.cloudwatch_log_group_arn,
          "${var.cloudwatch_log_group_arn}:*"
        ]
      },
      {
        # Drift 92: Pass replication role to S3
        Sid      = "PassReplicationRole"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = var.replication_role_arn
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "s3.amazonaws.com"
          }
        }
      },
      {
        # Drift 99: Secrets Manager rotation remediation
        Sid    = "SecretsManagerRotationRemediation"
        Effect = "Allow"
        Action = [
          "secretsmanager:DescribeSecret",
          "secretsmanager:RotateSecret",
          "secretsmanager:CancelRotateSecret"
        ]
        Resource = var.rds_master_user_secret_arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_baseline" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_baseline.arn
}

# Account-level remediation (EC2 account settings, EMR, Config, Cost Anomaly, Account Contact)
resource "aws_iam_policy" "detector_account" {
  name_prefix = "${var.project_name}-detector-account-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Account-level EC2 settings (IMDS, AMI sharing, serial console, EBS encryption)
        Sid    = "EC2AccountRemediation"
        Effect = "Allow"
        Action = [
          "ec2:ModifyInstanceMetadataDefaults",
          "ec2:GetInstanceMetadataDefaults",
          "ec2:EnableImageBlockPublicAccess",
          "ec2:GetImageBlockPublicAccessState",
          "ec2:DisableSerialConsoleAccess",
          "ec2:GetSerialConsoleAccessStatus",
          "ec2:EnableEbsEncryptionByDefault",
          "ec2:GetEbsEncryptionByDefault",
          "ec2:ModifyEbsDefaultKmsKeyId",
          "ec2:GetEbsDefaultKmsKeyId",
          "ec2:EnableSnapshotBlockPublicAccess",
          "ec2:GetSnapshotBlockPublicAccessState"
        ]
        Resource = "*"
      },
      {
        Sid    = "EMRRemediation"
        Effect = "Allow"
        Action = [
          "elasticmapreduce:PutBlockPublicAccessConfiguration",
          "elasticmapreduce:GetBlockPublicAccessConfiguration"
        ]
        Resource = "*"
      },
      {
        Sid    = "ConfigRemediation"
        Effect = "Allow"
        Action = [
          "config:StartConfigurationRecorder",
          "config:DescribeConfigurationRecorderStatus"
        ]
        Resource = "*"
      },
      {
        Sid    = "CostAnomalyRemediation"
        Effect = "Allow"
        Action = [
          "ce:UpdateAnomalySubscription",
          "ce:GetAnomalySubscriptions"
        ]
        Resource = "*"
      },
      {
        Sid    = "AccountContactRemediation"
        Effect = "Allow"
        Action = [
          "account:PutAlternateContact",
          "account:GetAlternateContact"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_account" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_account.arn
}

# IAM escalation remediation (drifts 100-112)
resource "aws_iam_policy" "detector_iam_escalation" {
  name_prefix = "${var.project_name}-detector-iam-esc-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Drift 100: CreatePolicyVersion remediation — delete rogue versions, restore default
        Sid    = "IAMPolicyVersionRemediation"
        Effect = "Allow"
        Action = [
          "iam:ListPolicyVersions",
          "iam:GetPolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:SetDefaultPolicyVersion",
          "iam:CreatePolicyVersion"
        ]
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/regresso/*"
      },
      {
        # Drift 100: Remove CreatePolicyVersion from app-developer user policy
        Sid    = "IAMUserPolicyRemediation"
        Effect = "Allow"
        Action = [
          "iam:PutUserPolicy",
          "iam:GetUserPolicy"
        ]
        Resource = var.iam_dev_user_arn
      },
      {
        # Drift 101: Remove lambda:CreateFunction from ec2-developers group + delete rogue functions
        Sid    = "LambdaPassroleRemediation"
        Effect = "Allow"
        Action = [
          "iam:PutGroupPolicy",
          "iam:GetGroupPolicy"
        ]
        Resource = var.iam_demo_group_arn
      },
      {
        # Drift 101: Delete rogue Lambda functions created by the escalation
        Sid    = "RogueLambdaCleanup"
        Effect = "Allow"
        Action = [
          "lambda:ListFunctions",
          "lambda:DeleteFunction",
          "lambda:GetFunction"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_iam_escalation" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_iam_escalation.arn
}

# Three-tier module remediation (drifts 11, 13-15, 32-33, 38, 42-54, 56, 77, 78-80, 91-93, 95)
resource "aws_iam_policy" "detector_three_tier" {
  name_prefix = "${var.project_name}-detector-three-tier-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # ec2:RevokeSecurityGroupIngress does not support tag-based IAM conditions.
        # Resource scoping is enforced in the Python handler (is_regresso_resource_by_tag).
        Sid    = "SGRemediation"
        Effect = "Allow"
        Action = [
          "ec2:RevokeSecurityGroupIngress",
          "ec2:RevokeSecurityGroupEgress",
          "ec2:AuthorizeSecurityGroupIngress",
          "ec2:AuthorizeSecurityGroupEgress",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSecurityGroupRules",
          "ec2:UpdateSecurityGroupRuleDescriptionsIngress",
          "ec2:UpdateSecurityGroupRuleDescriptionsEgress"
        ]
        Resource = "*"
      },
      {
        Sid    = "RDSRemediation"
        Effect = "Allow"
        Action = [
          "rds:ModifyDBInstance",
          "rds:DescribeDBInstances"
        ]
        Resource = var.three_tier_rds_instance_arn
      },
      {
        # Drift 104: RDS subnet group contains public (IGW-routed) subnets
        Sid    = "RDSSubnetGroupRemediation"
        Effect = "Allow"
        Action = [
          "rds:DescribeDBSubnetGroups",
          "rds:ModifyDBSubnetGroup"
        ]
        Resource = "*"
      },
      {
        # Drift 77: RDS snapshot public access
        Sid    = "RDSSnapshotRemediation"
        Effect = "Allow"
        Action = [
          "rds:DescribeDBSnapshotAttributes",
          "rds:ModifyDBSnapshotAttribute",
          "rds:DescribeDBSnapshots"
        ]
        Resource = "*"
      },
      {
        # Drift 90: RDS parameter group remediation
        Sid    = "RDSParameterRemediation"
        Effect = "Allow"
        Action = [
          "rds:ModifyDBParameterGroup",
          "rds:ResetDBParameterGroup"
        ]
        Resource = "*"
      },
      {
        # Drift 68: RDS event subscription remediation
        Sid    = "RDSEventSubscriptionRemediation"
        Effect = "Allow"
        Action = [
          "rds:CreateEventSubscription",
          "rds:DescribeEventSubscriptions",
          "rds:DeleteEventSubscription"
        ]
        Resource = "*"
      },
      {
        Sid    = "ALBRemediation"
        Effect = "Allow"
        Action = [
          "elasticloadbalancing:ModifyListener",
          "elasticloadbalancing:DescribeListeners"
        ]
        Resource = var.alb_https_listener_arn
      },
      {
        # ec2:CreateRoute / ec2:DescribeRouteTables do not support resource-level ARNs.
        # Resource scoping is enforced in the Python handler (route table ID check).
        Sid    = "RouteTableRemediation"
        Effect = "Allow"
        Action = [
          "ec2:CreateRoute",
          "ec2:DescribeRouteTables",
          "ec2:DescribeNatGateways"
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchAlarmRemediation"
        Effect = "Allow"
        Action = [
          "cloudwatch:EnableAlarmActions",
          "cloudwatch:DescribeAlarms",
          "cloudwatch:PutMetricAlarm"
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchMetricFilterRemediation"
        Effect = "Allow"
        Action = [
          "logs:PutMetricFilter",
          "logs:DescribeMetricFilters"
        ]
        Resource = "${var.cloudwatch_log_group_arn}:*"
      },
      {
        Sid    = "NACLRemediation"
        Effect = "Allow"
        Action = [
          "ec2:CreateNetworkAclEntry",
          "ec2:ReplaceNetworkAclEntry",
          "ec2:DeleteNetworkAclEntry",
          "ec2:DescribeNetworkAcls"
        ]
        Resource = "*"
      },
      {
        Sid    = "S3BucketRemediation"
        Effect = "Allow"
        Action = [
          "s3:PutBucketEncryption",
          "s3:GetBucketEncryption",
          "s3:GetEncryptionConfiguration",
          "s3:PutEncryptionConfiguration",
          "s3:PutBucketPolicy",
          "s3:GetBucketPolicy",
          "s3:DeleteBucketPolicy",
          "s3:PutBucketAcl",
          "s3:GetBucketAcl",
          "s3:PutBucketOwnershipControls",
          "s3:GetBucketOwnershipControls",
          "s3:PutBucketPublicAccessBlock",
          "s3:GetBucketPublicAccessBlock"
        ]
        Resource = [var.s3_assets_bucket_arn, var.s3_bucket_arn]
      },
      {
        Sid    = "LaunchTemplateRemediation"
        Effect = "Allow"
        Action = [
          "ec2:CreateLaunchTemplateVersion",
          "ec2:ModifyLaunchTemplate",
          "ec2:DescribeLaunchTemplateVersions",
          "ec2:RunInstances",
          "autoscaling:UpdateAutoScalingGroup",
          "autoscaling:DescribeAutoScalingGroups"
        ]
        Resource = "*"
      },
      {
        # Drift 86: VPC endpoint policy remediation
        Sid    = "VPCEndpointRemediation"
        Effect = "Allow"
        Action = [
          "ec2:ModifyVpcEndpoint",
          "ec2:DescribeVpcEndpoints"
        ]
        Resource = "*"
      },
      {
        # Drift 70: Pass monitoring role to RDS for Enhanced Monitoring
        Sid      = "PassMonitoringRole"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = var.rds_monitoring_role_arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_three_tier" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_three_tier.arn
}

# Serverless module remediation (drifts 18-22, 34-35, 83-84, 86, 88, 101-107)
resource "aws_iam_policy" "detector_serverless" {
  name_prefix = "${var.project_name}-detector-serverless-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "CloudFrontRemediation"
        Effect = "Allow"
        Action = [
          "cloudfront:GetDistribution",
          "cloudfront:GetDistributionConfig",
          "cloudfront:UpdateDistribution"
        ]
        Resource = var.cloudfront_distribution_arn
      },
      {
        Sid    = "CloudFrontLoggingBucket"
        Effect = "Allow"
        Action = [
          "s3:GetBucketAcl",
          "s3:PutBucketAcl"
        ]
        Resource = var.access_logs_bucket_arn
      },
      {
        Sid    = "APIGatewayRemediation"
        Effect = "Allow"
        Action = [
          "apigateway:GET",
          "apigateway:PATCH",
          "apigateway:PUT",
          "apigateway:POST"
        ]
        Resource = [
          "arn:aws:apigateway:${data.aws_region.current.name}::/restapis/${var.api_gateway_rest_api_id}/*"
        ]
      },
      {
        Sid    = "LambdaRemediation"
        Effect = "Allow"
        Action = [
          "lambda:DeleteFunctionUrlConfig",
          "lambda:GetFunctionUrlConfig",
          "lambda:GetPolicy",
          "lambda:AddPermission",
          "lambda:RemovePermission",
          "lambda:GetFunction",
          "lambda:GetFunctionConfiguration",
          "lambda:UpdateFunctionConfiguration"
        ]
        Resource = var.serverless_lambda_function_arn
      },
      {
        # Drift 83: decrypt/encrypt Lambda env vars (KMS-encrypted)
        Sid    = "KMSLambdaEnvVars"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:GenerateDataKey"
        ]
        Resource = var.kms_observability_key_arn
      },
      {
        Sid    = "DynamoDBRemediation"
        Effect = "Allow"
        Action = [
          "dynamodb:UpdateContinuousBackups",
          "dynamodb:DescribeContinuousBackups"
        ]
        Resource = var.serverless_dynamodb_table_arn
      },
      {
        Sid    = "WAFRemediation"
        Effect = "Allow"
        Action = [
          "wafv2:GetWebACL",
          "wafv2:GetWebACLForResource",
          "wafv2:AssociateWebACL",
          "wafv2:DisassociateWebACL",
          "wafv2:UpdateWebACL",
          "wafv2:GetLoggingConfiguration",
          "wafv2:PutLoggingConfiguration",
          "wafv2:DeleteLoggingConfiguration"
        ]
        Resource = [
          var.waf_web_acl_arn,
          var.cloudfront_distribution_arn
        ]
      },
      {
        Sid    = "WAFLogDelivery"
        Effect = "Allow"
        Action = [
          "logs:CreateLogDelivery",
          "logs:DeleteLogDelivery"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_serverless" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_serverless.arn
}

# Event-driven module remediation (drifts 23-25, 87)
resource "aws_iam_policy" "detector_event_driven" {
  name_prefix = "${var.project_name}-detector-event-driven-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SQSRemediation"
        Effect = "Allow"
        Action = [
          "sqs:SetQueueAttributes",
          "sqs:GetQueueAttributes"
        ]
        Resource = var.sqs_queue_arn
      },
      {
        # Drift 81 (event processor) + Drift 82: Lambda concurrency
        Sid    = "EventProcessorRemediation"
        Effect = "Allow"
        Action = [
          "lambda:GetPolicy",
          "lambda:RemovePermission",
          "lambda:GetFunction",
          "lambda:GetFunctionConcurrency",
          "lambda:PutFunctionConcurrency",
          "lambda:DeleteFunctionConcurrency"
        ]
        Resource = var.event_processor_function_arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_event_driven" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_event_driven.arn
}

# Detection-only permissions — read-only for manual remediation scenarios (drifts 60-75, 94, 112)
resource "aws_iam_policy" "detector_detection_only" {
  name_prefix = "${var.project_name}-detector-detection-"
  path        = "/${var.project_name}/"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Drifts 60-65: IAM user/group/policy/role detection
        Sid    = "IAMDetection"
        Effect = "Allow"
        Action = [
          "iam:ListAttachedUserPolicies",
          "iam:ListAttachedGroupPolicies",
          "iam:ListUserPolicies",
          "iam:ListGroupPolicies",
          "iam:GetPolicy",
          "iam:GetPolicyVersion",
          "iam:GetRole",
          "iam:GetUser",
          "iam:ListUsers",
          "iam:GetLoginProfile"
        ]
        Resource = "*"
      },
      {
        # Drift 67: Default VPC detection
        Sid    = "VPCDetection"
        Effect = "Allow"
        Action = [
          "ec2:DescribeVpcs"
        ]
        Resource = "*"
      },
      {
        # Drift 72: KMS key policy detection
        Sid    = "KMSPolicyDetection"
        Effect = "Allow"
        Action = [
          "kms:GetKeyPolicy",
          "kms:ListKeys"
        ]
        Resource = var.kms_key_arn
      },
      {
        # Drift 75: KMS storage key policy detection
        Sid    = "KMSStorageKeyDetection"
        Effect = "Allow"
        Action = [
          "kms:GetKeyPolicy"
        ]
        Resource = "arn:aws:kms:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:key/${var.kms_storage_key_id}"
      },
      {
        # Drift 69: RDS parameter group detection
        Sid    = "RDSParameterDetection"
        Effect = "Allow"
        Action = [
          "rds:DescribeDBParameters",
          "rds:DescribeDBParameterGroups"
        ]
        Resource = "*"
      },
      {
        # Drift 73-74: EC2 instance profile / ASG detection
        Sid    = "ASGDetection"
        Effect = "Allow"
        Action = [
          "autoscaling:DescribeLaunchConfigurations",
          "ec2:DescribeIamInstanceProfileAssociations",
          "iam:ListInstanceProfiles"
        ]
        Resource = "*"
      },
      {
        # Drift 89: IAM PassRole detection — need to read inline policies
        Sid    = "IAMInlinePolicyDetection"
        Effect = "Allow"
        Action = [
          "iam:GetGroupPolicy",
          "iam:GetUserPolicy"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "detector_detection_only" {
  role       = aws_iam_role.drift_detector.name
  policy_arn = aws_iam_policy.detector_detection_only.arn
}

resource "aws_sns_topic" "drift_detector_dlq" {
  name              = "${var.project_name}-drift-detector-dlq"
  kms_master_key_id = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-drift-detector-dlq"
  }
}

resource "aws_ssm_parameter" "drift_detector_config" {
  name = "/${var.project_name}/drift-detector/config"
  tier = "Advanced"
  type = "String"
  value = jsonencode({
    AUTO_REMEDIATE                  = tostring(var.auto_remediate)
    PROJECT_NAME                    = var.project_name
    S3_BUCKET_ID                    = var.s3_bucket_id
    CLOUDTRAIL_NAME                 = var.cloudtrail_name
    CLOUDTRAIL_ARN                  = var.cloudtrail_arn
    KMS_KEY_ID                      = var.kms_key_id
    KMS_KEY_ARN                     = var.kms_key_arn
    IAM_ROLE_NAME                   = var.iam_role_name
    IAM_POLICY_NAME                 = var.iam_policy_name
    SNS_TOPIC_ARN                   = var.sns_topic_arn
    CLOUDWATCH_LOG_GROUP_NAME       = var.cloudwatch_log_group_name
    EC2_SG_ID                       = var.ec2_security_group_id
    DEFAULT_SG_ID                   = var.default_security_group_id
    LAUNCH_TEMPLATE_ID              = var.launch_template_id
    ASG_NAME                        = var.asg_name
    THREE_TIER_RDS_INSTANCE_ID      = var.three_tier_rds_instance_id
    CLOUDFRONT_DIST_ID              = var.cloudfront_distribution_id
    APIGW_REST_API_ID               = var.api_gateway_rest_api_id
    APIGW_REST_API_NAME             = var.api_gateway_rest_api_name
    APIGW_STAGE_NAME                = var.api_gateway_stage_name
    APIGW_LOG_GROUP_ARN             = var.apigw_log_group_arn
    SERVERLESS_LAMBDA_FUNCTION_NAME = var.serverless_lambda_function_name
    SERVERLESS_DYNAMODB_TABLE_NAME  = var.serverless_dynamodb_table_name
    KMS_OBSERVABILITY_KEY_ARN       = var.kms_observability_key_arn
    SQS_QUEUE_URL                   = var.sqs_queue_url
    SQS_QUEUE_ARN                   = var.sqs_queue_arn
    SQS_QUEUE_NAME                  = var.sqs_queue_name
    SQS_DLQ_ARN                     = var.sqs_dlq_arn
    ALB_HTTPS_LISTENER_ARN          = var.alb_https_listener_arn
    PRIVATE_ROUTE_TABLE_ID          = var.private_route_table_id
    NAT_GATEWAY_ID                  = var.nat_gateway_id
    WAF_WEB_ACL_ARN                 = var.waf_web_acl_arn
    CONFIG_RECORDER_NAME            = var.config_recorder_name
    COST_ANOMALY_SUBSCRIPTION_ARN   = var.cost_anomaly_subscription_arn
    THREE_TIER_ALARM_NAMES          = jsonencode(var.three_tier_alarm_names)
    ALB_SG_ID                       = var.alb_security_group_id
    RDS_SG_ID                       = var.rds_security_group_id
    PRIVATE_NACL_ID                 = var.private_nacl_id
    VPC_CIDR                        = var.vpc_cidr
    ASSETS_BUCKET_ID                = var.s3_assets_bucket_id
    ASSETS_BUCKET_ARN               = var.s3_assets_bucket_arn
    KMS_STORAGE_KEY_ARN             = var.kms_storage_key_arn
    ACCESS_LOGS_BUCKET_ID           = var.access_logs_bucket_id
    IAM_DEMO_USER_NAME              = var.iam_demo_user_name
    IAM_DEMO_GROUP_NAME             = var.iam_demo_group_name
    IAM_NOTACTION_POLICY_ARN        = var.iam_notaction_policy_arn
    IAM_NOTACTION_POLICY_NAME       = var.iam_notaction_policy_name
    IAM_CROSS_ACCOUNT_ROLE_NAME     = var.iam_cross_account_role_name
    IAM_DEV_USER_NAME               = var.iam_dev_user_name
    IAM_PERMISSIONS_BOUNDARY_ARN    = var.iam_permissions_boundary_arn
    IAM_LEGACY_USER_NAME            = var.iam_legacy_user_name
    RDS_PARAMETER_GROUP_NAME        = var.rds_parameter_group_name
    RDS_EVENT_SUBSCRIPTION_NAME     = var.rds_event_subscription_name
    RDS_MONITORING_ROLE_ARN         = var.rds_monitoring_role_arn
    EC2_INSTANCE_PROFILE_NAME       = var.ec2_instance_profile_name
    EC2_ROLE_NAME                   = var.ec2_role_name
    EVENT_PROCESSOR_FUNCTION_NAME   = var.event_processor_function_name
    SNS_DELIVERY_LOGGING_ROLE_ARN   = var.sns_delivery_logging_role_arn
    ACCESS_LOGS_BUCKET_DOMAIN       = var.access_logs_bucket_domain
    S3_VPC_ENDPOINT_ID              = var.s3_vpc_endpoint_id
    KMS_STORAGE_KEY_ID              = var.kms_storage_key_id
    CLOUDTRAIL_REPLICA_BUCKET_ARN   = var.cloudtrail_replica_bucket_arn
    REPLICATION_ROLE_ARN            = var.replication_role_arn
    REPLICA_KMS_KEY_ARN             = var.replica_kms_key_arn
    LEGACY_ACCESS_KEY_ID            = var.legacy_access_key_id
    LEGACY_SECOND_ACCESS_KEY_ID     = var.legacy_second_access_key_id
    WAF_LOG_GROUP_ARN               = var.waf_log_group_arn
    RDS_MASTER_USER_SECRET_ARN      = var.rds_master_user_secret_arn
  })

  tags = {
    Name = "${var.project_name}-drift-detector-config"
  }
}

resource "aws_lambda_function" "drift_detector" {
  function_name    = "${var.project_name}-drift-detector"
  role             = aws_iam_role.drift_detector.arn
  handler          = "index.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.drift_detector.output_path
  source_code_hash = data.archive_file.drift_detector.output_base64sha256
  timeout          = 30
  memory_size      = 256
  kms_key_arn      = var.kms_observability_key_arn

  dead_letter_config {
    target_arn = aws_sns_topic.drift_detector_dlq.arn
  }

  environment {
    variables = {
      CONFIG_SSM_PARAM = aws_ssm_parameter.drift_detector_config.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.drift_detector]

  tags = {
    Name = "${var.project_name}-drift-detector"
  }
}
