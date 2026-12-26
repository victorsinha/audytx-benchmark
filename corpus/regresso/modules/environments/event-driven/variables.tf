variable "project_name" {
  type = string
}

variable "kms_observability_key_arn" {
  description = "KMS observability key ARN for SQS and DynamoDB encryption"
  type        = string
}

# Drift toggles

variable "drift_sqs_no_encryption" {
  type = bool
}

variable "drift_sqs_public_policy" {
  type = bool
}

variable "drift_event_dlq_disabled" {
  type = bool
}

# Auto-remediation drift toggles (90)

variable "drift_lambda_zero_concurrency" {
  type = bool
}
