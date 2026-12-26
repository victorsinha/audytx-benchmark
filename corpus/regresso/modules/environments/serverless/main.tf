data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# S3 bucket for static website content

resource "aws_s3_bucket" "static" {
  bucket        = "${var.project_name}-static-${data.aws_caller_identity.current.account_id}"
  force_destroy = true

  tags = {
    Name = "${var.project_name}-static-site"
  }
}

resource "aws_s3_bucket_versioning" "static" {
  bucket = aws_s3_bucket.static.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "static" {
  bucket = aws_s3_bucket.static.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_storage_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_logging" "static" {
  bucket        = aws_s3_bucket.static.id
  target_bucket = var.access_logs_bucket_id
  target_prefix = "s3/static-site/"
}

resource "aws_s3_bucket_public_access_block" "static" {
  bucket = aws_s3_bucket.static.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "static" {
  bucket = aws_s3_bucket.static.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Upload a simple index.html
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.static.id
  key          = "index.html"
  content_type = "text/html"
  content      = <<-HTML
    <!DOCTYPE html>
    <html><head><title>Regresso</title></head>
    <body><h1>Regresso Serverless Web App</h1><p>Static site served via CloudFront.</p></body>
    </html>
  HTML
}

# WAF web ACL for CloudFront — rate-limiting rule
resource "aws_wafv2_web_acl" "cloudfront" {
  name  = "${var.project_name}-cloudfront-waf"
  scope = "CLOUDFRONT"

  default_action {
    allow {}
  }

  # Drift 95: Rate-limit rule removed when drift_waf_no_rate_limit
  dynamic "rule" {
    for_each = var.drift_waf_no_rate_limit ? [] : [1]
    content {
      name     = "rate-limit"
      priority = 1

      action {
        block {}
      }

      statement {
        rate_based_statement {
          limit              = 1000
          aggregate_key_type = "IP"
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.project_name}-rate-limit"
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.project_name}-cloudfront-waf"
    sampled_requests_enabled   = true
  }

  tags = {
    Name = "${var.project_name}-cloudfront-waf"
  }
}

# CloudFront OAC for S3 access

resource "aws_cloudfront_origin_access_control" "static" {
  name                              = "${var.project_name}-static-oac"
  description                       = "OAC for static site S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# CloudFront distribution — HTTPS redirect by default, HTTP when drifted

resource "aws_cloudfront_distribution" "static" {
  enabled             = true
  default_root_object = var.drift_cloudfront_no_root_object ? "" : "index.html"
  comment             = "${var.project_name} serverless web app"
  web_acl_id          = var.drift_cloudfront_no_waf ? "" : aws_wafv2_web_acl.cloudfront.arn

  origin {
    domain_name              = aws_s3_bucket.static.bucket_regional_domain_name
    origin_id                = "s3-static"
    origin_access_control_id = aws_cloudfront_origin_access_control.static.id
  }

  default_cache_behavior {
    target_origin_id           = "s3-static"
    viewer_protocol_policy     = var.drift_cloudfront_http ? "allow-all" : "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    response_headers_policy_id = "67f7725c-6f97-4210-82d7-5512b31e9d03" # AWS Managed SecurityHeadersPolicy

    compress        = true
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6" # AWS Managed CachingOptimized
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  dynamic "logging_config" {
    for_each = var.drift_cloudfront_no_logging ? [] : [1]
    content {
      bucket          = var.access_logs_bucket_domain
      prefix          = "cloudfront/"
      include_cookies = false
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "${var.project_name}-cloudfront"
  }
}

# S3 bucket policy — allow CloudFront OAC + enforce TLS

resource "aws_s3_bucket_policy" "static" {
  bucket = aws_s3_bucket.static.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontOAC"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.static.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.static.arn
          }
        }
      },
      {
        Sid       = "EnforceTLS"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.static.arn,
          "${aws_s3_bucket.static.arn}/*"
        ]
        Condition = {
          Bool = { "aws:SecureTransport" = "false" }
        }
      }
    ]
  })
}

# Lambda backend for API

data "archive_file" "serverless" {
  type        = "zip"
  source_file = "${path.module}/../../../lambda/serverless/index.py"
  output_path = "${path.module}/../../../lambda/serverless/index.zip"
}

resource "aws_iam_role" "api_lambda" {
  name_prefix = "${var.project_name}-api-lambda-"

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
    Name = "${var.project_name}-api-lambda-role"
  }
}

resource "aws_cloudwatch_log_group" "api_lambda" {
  name              = "/aws/lambda/${var.project_name}-api"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-api-lambda-logs"
  }
}

resource "aws_iam_role_policy" "api_lambda_logs" {
  name_prefix = "${var.project_name}-api-lambda-logs-"
  role        = aws_iam_role.api_lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AllowCloudWatchLogs"
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "${aws_cloudwatch_log_group.api_lambda.arn}:*"
    }]
  })
}

resource "aws_iam_role_policy" "api_lambda_dynamodb" {
  name_prefix = "${var.project_name}-api-lambda-ddb-"
  role        = aws_iam_role.api_lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DynamoDBAccess"
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Query",
          "dynamodb:Scan"
        ]
        Resource = aws_dynamodb_table.serverless.arn
      },
      {
        Sid    = "KMSDecrypt"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]
        Resource = var.kms_storage_key_arn
      },
      {
        Sid    = "DLQAccess"
        Effect = "Allow"
        Action = [
          "sqs:SendMessage"
        ]
        Resource = aws_sqs_queue.api_lambda_dlq.arn
      }
    ]
  })
}

resource "aws_sqs_queue" "api_lambda_dlq" {
  name              = "${var.project_name}-api-lambda-dlq"
  kms_master_key_id = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-api-lambda-dlq"
  }
}

# Drift 83: Secrets Manager secret for DB password (baseline secure state)
resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${var.project_name}/db-password"
  kms_key_id              = var.kms_observability_key_arn
  recovery_window_in_days = 0

  tags = {
    Name = "${var.project_name}-db-password"
  }
}

resource "random_password" "db_password" {
  length  = 32
  special = true
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = var.drift_lambda_plaintext_secret ? "SuperSecret123!" : random_password.db_password.result
}

resource "aws_lambda_function" "api" {
  function_name    = "${var.project_name}-api"
  role             = aws_iam_role.api_lambda.arn
  handler          = "index.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.serverless.output_path
  source_code_hash = data.archive_file.serverless.output_base64sha256
  timeout          = 10
  memory_size      = 128
  kms_key_arn      = var.kms_observability_key_arn

  dead_letter_config {
    target_arn = aws_sqs_queue.api_lambda_dlq.arn
  }

  # Drift 96: X-Ray tracing disabled when drift_lambda_no_tracing
  tracing_config {
    mode = var.drift_lambda_no_tracing ? "PassThrough" : "Active"
  }

  environment {
    variables = {
      TABLE_NAME             = aws_dynamodb_table.serverless.name
      DB_PASSWORD            = var.drift_lambda_plaintext_secret ? "SuperSecret123!" : aws_secretsmanager_secret.db_password.arn
      DB_PASSWORD_SECRET_ARN = aws_secretsmanager_secret.db_password.arn
    }
  }

  depends_on = [aws_cloudwatch_log_group.api_lambda]

  tags = {
    Name = "${var.project_name}-api-lambda"
  }
}

# Lambda function URL — drift toggle creates public URL with no auth

resource "aws_lambda_function_url" "api" {
  count = var.drift_lambda_public ? 1 : 0

  function_name      = aws_lambda_function.api.function_name
  authorization_type = "NONE"
}

resource "aws_lambda_permission" "function_url_public" {
  count = var.drift_lambda_public ? 1 : 0

  statement_id           = "FunctionURLAllowPublicAccess"
  action                 = "lambda:InvokeFunctionUrl"
  function_name          = aws_lambda_function.api.function_name
  principal              = "*"
  function_url_auth_type = "NONE"
}

# DynamoDB table for serverless app

resource "aws_dynamodb_table" "serverless" {
  name         = "${var.project_name}-serverless"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  point_in_time_recovery {
    enabled = !var.drift_dynamodb_no_pitr
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_storage_key_arn
  }

  tags = {
    Name = "${var.project_name}-serverless-table"
  }
}

# API Gateway REST API

resource "aws_api_gateway_rest_api" "main" {
  name        = "${var.project_name}-api"
  description = "Regresso serverless web app API"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${var.project_name}-api"
  }
}

resource "aws_api_gateway_resource" "proxy" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  parent_id   = aws_api_gateway_rest_api.main.root_resource_id
  path_part   = "{proxy+}"
}

resource "aws_api_gateway_method" "proxy" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.proxy.id
  http_method   = "ANY"
  authorization = var.drift_apigw_no_auth ? "NONE" : "AWS_IAM"
}

resource "aws_api_gateway_integration" "proxy" {
  rest_api_id             = aws_api_gateway_rest_api.main.id
  resource_id             = aws_api_gateway_resource.proxy.id
  http_method             = aws_api_gateway_method.proxy.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.api.invoke_arn
}

# Drift 81: Swaps scoped API Gateway principal to wildcard "*"
resource "aws_lambda_permission" "apigw" {
  statement_id  = "AllowAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api.function_name
  principal     = var.drift_lambda_public_policy ? "*" : "apigateway.amazonaws.com"
  source_arn    = var.drift_lambda_public_policy ? null : "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}

# API Gateway deployment + stage

resource "aws_api_gateway_deployment" "main" {
  rest_api_id = aws_api_gateway_rest_api.main.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.proxy.id,
      aws_api_gateway_method.proxy.id,
      aws_api_gateway_integration.proxy.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

# API Gateway access logging

resource "aws_cloudwatch_log_group" "apigw" {
  name              = "/${var.project_name}/apigateway"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-apigw-logs"
  }
}

resource "aws_api_gateway_stage" "main" {
  deployment_id = aws_api_gateway_deployment.main.id
  rest_api_id   = aws_api_gateway_rest_api.main.id
  stage_name    = "prod"

  dynamic "access_log_settings" {
    for_each = var.drift_apigw_no_logging ? [] : [1]
    content {
      destination_arn = aws_cloudwatch_log_group.apigw.arn
      format = jsonencode({
        requestId      = "$context.requestId"
        ip             = "$context.identity.sourceIp"
        caller         = "$context.identity.caller"
        user           = "$context.identity.user"
        requestTime    = "$context.requestTime"
        httpMethod     = "$context.httpMethod"
        resourcePath   = "$context.resourcePath"
        status         = "$context.status"
        protocol       = "$context.protocol"
        responseLength = "$context.responseLength"
      })
    }
  }

  tags = {
    Name = "${var.project_name}-api-stage"
  }
}

# API Gateway throttling — removed when drifted
resource "aws_api_gateway_method_settings" "throttling" {
  count       = var.drift_apigw_no_throttling ? 0 : 1
  rest_api_id = aws_api_gateway_rest_api.main.id
  stage_name  = aws_api_gateway_stage.main.stage_name
  method_path = "*/*"

  settings {
    throttling_rate_limit  = 100
    throttling_burst_limit = 50
  }
}

# IAM role for API Gateway CloudWatch logging
resource "aws_api_gateway_account" "main" {
  cloudwatch_role_arn = aws_iam_role.apigw_cloudwatch.arn
}

resource "aws_iam_role" "apigw_cloudwatch" {
  name_prefix = "${var.project_name}-apigw-cw-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "apigateway.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })

  tags = {
    Name = "${var.project_name}-apigw-cloudwatch-role"
  }
}

resource "aws_iam_role_policy_attachment" "apigw_cloudwatch" {
  role       = aws_iam_role.apigw_cloudwatch.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonAPIGatewayPushToCloudWatchLogs"
}

# WAF logging — Drift 97: disabled when drift_waf_no_logging
# WAF logging requires log group name to start with "aws-waf-logs-"

resource "aws_cloudwatch_log_group" "waf" {
  name              = "aws-waf-logs-${var.project_name}"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-waf-logs"
  }
}

resource "aws_wafv2_web_acl_logging_configuration" "cloudfront" {
  count = var.drift_waf_no_logging ? 0 : 1

  log_destination_configs = [aws_cloudwatch_log_group.waf.arn]
  resource_arn            = aws_wafv2_web_acl.cloudfront.arn
}
