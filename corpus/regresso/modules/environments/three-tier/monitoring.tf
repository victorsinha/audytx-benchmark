# Monitoring — CloudWatch dashboard, alarms, RDS event subscription

# Dashboard — ALB, ASG, and RDS metrics at a glance

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-three-tier-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", aws_lb.main.arn_suffix, { "stat" = "Sum" }],
            [".", "TargetResponseTime", ".", ".", { "stat" = "Average" }],
            [".", "HTTPCode_Target_2XX_Count", ".", ".", { "stat" = "Sum" }],
            [".", "HTTPCode_Target_4XX_Count", ".", ".", { "stat" = "Sum" }],
            [".", "HTTPCode_Target_5XX_Count", ".", ".", { "stat" = "Sum" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ALB Metrics"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", aws_autoscaling_group.main.name, { "stat" = "Average" }],
            [".", "GroupInServiceInstances", ".", ".", { "stat" = "Average" }],
            [".", "GroupTotalInstances", ".", ".", { "stat" = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "Auto Scaling Metrics"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", aws_db_instance.main.identifier, { "stat" = "Average" }],
            [".", "DatabaseConnections", ".", ".", { "stat" = "Average" }],
            [".", "FreeableMemory", ".", ".", { "stat" = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "RDS Metrics"
        }
      }
    ]
  })
}

# Alarms — all route to baseline SNS topic

resource "aws_cloudwatch_metric_alarm" "alb_high_5xx" {
  alarm_name          = "${var.project_name}-three-tier-alb-high-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "ALB 5xx error rate exceeded threshold"
  treat_missing_data  = "notBreaching"
  actions_enabled     = !var.drift_alarm_actions_disabled
  alarm_actions       = [var.sns_topic_arn]
  ok_actions          = [var.sns_topic_arn]

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }
}

resource "aws_cloudwatch_metric_alarm" "asg_cpu_high" {
  alarm_name          = "${var.project_name}-three-tier-asg-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "EC2 CPU above 80%"
  treat_missing_data  = "notBreaching"
  actions_enabled     = !var.drift_alarm_actions_disabled
  alarm_actions       = [var.sns_topic_arn]
  ok_actions          = [var.sns_topic_arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.main.name
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_cpu_high" {
  alarm_name          = "${var.project_name}-three-tier-rds-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "RDS CPU above 80%"
  treat_missing_data  = "notBreaching"
  actions_enabled     = !var.drift_alarm_actions_disabled
  alarm_actions       = [var.sns_topic_arn]
  ok_actions          = [var.sns_topic_arn]

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_low_storage" {
  alarm_name          = "${var.project_name}-three-tier-rds-low-storage"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 5368709120 # 5 GB in bytes
  alarm_description   = "RDS free storage space below 5 GB"
  treat_missing_data  = "notBreaching"
  actions_enabled     = !var.drift_alarm_actions_disabled
  alarm_actions       = [var.sns_topic_arn]
  ok_actions          = [var.sns_topic_arn]

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.identifier
  }
}

# RDS event subscription — failover, failure, low storage events → SNS
# Drift #68: Delete the event subscription (lose RDS instance alerts)

resource "aws_db_event_subscription" "instance" {
  count = var.drift_rds_event_subscription_deleted ? 0 : 1

  name      = "${var.project_name}-three-tier-rds-events"
  sns_topic = var.sns_topic_arn

  source_type = "db-instance"
  source_ids  = [aws_db_instance.main.identifier]

  event_categories = [
    "availability",
    "deletion",
    "failover",
    "failure",
    "low storage",
    "maintenance",
    "notification",
    "recovery",
  ]

  lifecycle {
    replace_triggered_by = [aws_db_instance.main.id]
  }
}
