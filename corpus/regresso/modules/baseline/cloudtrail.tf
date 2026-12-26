# CloudTrail — multi-region, KMS encrypted, CloudWatch Logs integration

resource "aws_cloudtrail" "main" {
  name                          = "${var.project_name}-trail"
  s3_bucket_name                = aws_s3_bucket.cloudtrail.id
  sns_topic_name                = aws_sns_topic.main.arn
  enable_logging                = !var.drift_cloudtrail_disabled
  is_multi_region_trail         = !var.drift_cloudtrail_not_multiregion
  include_global_service_events = true
  enable_log_file_validation    = !var.drift_cloudtrail_no_validation
  kms_key_id                    = var.drift_cloudtrail_no_kms ? null : aws_kms_key.observability.arn

  cloud_watch_logs_group_arn = "${aws_cloudwatch_log_group.cloudtrail.arn}:*"
  cloud_watch_logs_role_arn  = aws_iam_role.cloudtrail_cloudwatch.arn

  advanced_event_selector {
    name = "ManagementEvents"
    field_selector {
      field  = "eventCategory"
      equals = ["Management"]
    }
  }

  depends_on = [aws_s3_bucket_policy.cloudtrail, aws_sns_topic_policy.main]

  tags = {
    Name = "${var.project_name}-trail"
  }
}
