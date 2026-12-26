variable "project_name" {
  type = string
}

variable "kms_compute_key_arn" {
  description = "KMS compute key ARN (reserved for future use)"
  type        = string
}

variable "kms_observability_key_arn" {
  description = "KMS observability key ARN for CloudWatch log groups"
  type        = string
}

variable "kms_storage_key_arn" {
  description = "KMS storage key ARN for S3 and DynamoDB encryption"
  type        = string
}

variable "access_logs_bucket_domain" {
  description = "Domain name of the access logs S3 bucket for CloudFront logging"
  type        = string
}

variable "access_logs_bucket_id" {
  description = "ID of the access logs S3 bucket for S3 access logging"
  type        = string
}

# Drift toggles

variable "drift_cloudfront_http" {
  type = bool
}

variable "drift_apigw_no_auth" {
  type = bool
}

variable "drift_apigw_no_logging" {
  type = bool
}

variable "drift_lambda_public" {
  type = bool
}

variable "drift_dynamodb_no_pitr" {
  type = bool
}

variable "drift_cloudfront_no_waf" {
  type = bool
}

variable "drift_apigw_no_throttling" {
  type = bool
}

# Auto-remediation drift toggles (86-87, 89, 91)

variable "drift_cloudfront_no_root_object" {
  type = bool
}

variable "drift_cloudfront_no_logging" {
  type = bool
}

variable "drift_lambda_public_policy" {
  type = bool
}

variable "drift_lambda_plaintext_secret" {
  type = bool
}

# New drift toggles (105-107)

variable "drift_waf_no_rate_limit" {
  type = bool
}

variable "drift_lambda_no_tracing" {
  type = bool
}

variable "drift_waf_no_logging" {
  type = bool
}
