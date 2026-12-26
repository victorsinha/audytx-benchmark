# CloudWatch — log group for CloudTrail, data protection, alarms, dashboard

# ---------------------------------------------------------------------------
# CloudWatch Log Group for CloudTrail
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "cloudtrail" {
  name              = "/aws/cloudtrail/${var.project_name}"
  retention_in_days = var.drift_log_retention_reduced ? 1 : 90
  kms_key_id        = aws_kms_key.observability.arn

  tags = {
    Name = "${var.project_name}-cloudtrail-logs"
  }
}

# Data protection — mask credentials that appear in CloudTrail logs
resource "aws_cloudwatch_log_data_protection_policy" "cloudtrail" {
  count          = var.drift_data_protection_disabled ? 0 : 1
  log_group_name = aws_cloudwatch_log_group.cloudtrail.name

  policy_document = jsonencode({
    Name    = "data-protection-policy"
    Version = "2021-06-01"
    Statement = [
      {
        Sid = "audit-policy"
        DataIdentifier = [
          "arn:aws:dataprotection::aws:data-identifier/AwsSecretKey",
          "arn:aws:dataprotection::aws:data-identifier/OpenSshPrivateKey",
          "arn:aws:dataprotection::aws:data-identifier/PgpPrivateKey",
          "arn:aws:dataprotection::aws:data-identifier/PkcsPrivateKey",
          "arn:aws:dataprotection::aws:data-identifier/PuttyPrivateKey"
        ]
        Operation = {
          Audit = {
            FindingsDestination = {}
          }
        }
      },
      {
        Sid = "redact-policy"
        DataIdentifier = [
          "arn:aws:dataprotection::aws:data-identifier/AwsSecretKey",
          "arn:aws:dataprotection::aws:data-identifier/OpenSshPrivateKey",
          "arn:aws:dataprotection::aws:data-identifier/PgpPrivateKey",
          "arn:aws:dataprotection::aws:data-identifier/PkcsPrivateKey",
          "arn:aws:dataprotection::aws:data-identifier/PuttyPrivateKey"
        ]
        Operation = {
          Deidentify = {
            MaskConfig = {}
          }
        }
      }
    ]
  })
}

# IAM role for CloudTrail → CloudWatch Logs delivery
resource "aws_iam_role" "cloudtrail_cloudwatch" {
  name_prefix = "${var.project_name}-ct-cw-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AllowCloudTrailAssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "cloudtrail.amazonaws.com"
      }
      Action = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })

  tags = {
    Name = "${var.project_name}-cloudtrail-cloudwatch-role"
  }
}

resource "aws_iam_role_policy" "cloudtrail_cloudwatch" {
  name = "${var.project_name}-cloudtrail-cloudwatch-policy"
  role = aws_iam_role.cloudtrail_cloudwatch.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "${aws_cloudwatch_log_group.cloudtrail.arn}:*"
    }]
  })
}

# ---------------------------------------------------------------------------
# Metric Filters + Alarms (dashboard only, no SNS notifications)
# ---------------------------------------------------------------------------
locals {
  alarm_namespace = "${var.project_name}/SecurityAlarms"

  security_alarms = {
    iam-policy-changes = {
      pattern     = "{($.eventName=DeleteGroupPolicy)||($.eventName=DeleteRolePolicy)||($.eventName=DeleteUserPolicy)||($.eventName=PutGroupPolicy)||($.eventName=PutRolePolicy)||($.eventName=PutUserPolicy)||($.eventName=CreatePolicy)||($.eventName=DeletePolicy)||($.eventName=CreatePolicyVersion)||($.eventName=DeletePolicyVersion)||($.eventName=AttachRolePolicy)||($.eventName=DetachRolePolicy)||($.eventName=AttachUserPolicy)||($.eventName=DetachUserPolicy)||($.eventName=AttachGroupPolicy)||($.eventName=DetachGroupPolicy)}"
      metric_name = "IAMPolicyChanges"
      description = "IAM policy created, modified, attached, or deleted"
      threshold   = 1
    }
    kms-cmk-changes = {
      pattern     = "{($.eventSource=kms.amazonaws.com)&&(($.eventName=DisableKey)||($.eventName=ScheduleKeyDeletion))}"
      metric_name = "KMSCMKChanges"
      description = "KMS key disabled or scheduled for deletion"
      threshold   = 1
    }
  }
}

resource "aws_cloudwatch_log_metric_filter" "security" {
  for_each = local.security_alarms

  name           = "${var.project_name}-${each.key}"
  pattern        = each.value.pattern
  log_group_name = aws_cloudwatch_log_group.cloudtrail.name

  metric_transformation {
    name      = each.value.metric_name
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "security" {
  for_each = local.security_alarms

  alarm_name          = "${var.project_name}-${each.key}"
  alarm_description   = each.value.description
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = each.value.metric_name
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = each.value.threshold
  treat_missing_data  = "notBreaching"
}

# ---------------------------------------------------------------------------
# CloudTrail Config Changes Alarm — toggleable for drift #59
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "cloudtrail_changes" {
  count = var.drift_cloudtrail_alarm_disabled ? 0 : 1

  name           = "${var.project_name}-cloudtrail-config-changes"
  pattern        = "{($.eventName=CreateTrail)||($.eventName=UpdateTrail)||($.eventName=DeleteTrail)||($.eventName=StartLogging)||($.eventName=StopLogging)}"
  log_group_name = aws_cloudwatch_log_group.cloudtrail.name

  metric_transformation {
    name      = "CloudTrailConfigChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "cloudtrail_changes" {
  count = var.drift_cloudtrail_alarm_disabled ? 0 : 1

  alarm_name          = "${var.project_name}-cloudtrail-config-changes"
  alarm_description   = "CloudTrail configuration created, updated, deleted, or logging toggled"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "CloudTrailConfigChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
}

# ---------------------------------------------------------------------------
# Dashboard
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_dashboard" "security" {
  dashboard_name = "${var.project_name}-security-alarms"

  dashboard_body = jsonencode({
    widgets = concat(
      [{
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 2
        properties = {
          markdown = "# ${var.project_name} Security Alarms\nCIS-aligned CloudWatch alarms monitoring CloudTrail events. Dashboard-only — no SNS notifications."
        }
      }],
      [
        for i, key in sort(keys(local.security_alarms)) : {
          type   = "metric"
          x      = (i % 3) * 8
          y      = 2 + floor(i / 3) * 6
          width  = 8
          height = 6
          properties = {
            title = replace(key, "-", " ")
            metrics = [
              [local.alarm_namespace, local.security_alarms[key].metric_name, { stat = "Sum", period = 300 }]
            ]
            view    = "timeSeries"
            stacked = false
            region  = data.aws_region.current.name
            period  = 300
            yAxis   = { left = { min = 0 } }
            annotations = {
              horizontal = [{
                label = "Alarm threshold"
                value = local.security_alarms[key].threshold
                color = "#d62728"
              }]
            }
          }
        }
      ]
    )
  })
}
