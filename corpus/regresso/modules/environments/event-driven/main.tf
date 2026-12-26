data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# SQS dead-letter queue — always exists, referenced by main queue when drift is off

resource "aws_sqs_queue" "dlq" {
  name              = "${var.project_name}-events-dlq"
  kms_master_key_id = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-events-dlq"
  }
}

# SQS main queue — encrypted, with DLQ, private policy by default

resource "aws_sqs_queue" "events" {
  name              = "${var.project_name}-events"
  kms_master_key_id = var.drift_sqs_no_encryption ? null : var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-events"
  }
}

# Separate resource so Terraform can actually remove the redrive policy
resource "aws_sqs_queue_redrive_policy" "events" {
  count     = var.drift_event_dlq_disabled ? 0 : 1
  queue_url = aws_sqs_queue.events.url
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = 3
  })
}

# SQS queue policy — private by default, public when drifted

resource "aws_sqs_queue_policy" "events" {
  queue_url = aws_sqs_queue.events.id

  policy = var.drift_sqs_public_policy ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "PublicAccess"
      Effect    = "Allow"
      Principal = "*"
      Action    = "sqs:*"
      Resource  = aws_sqs_queue.events.arn
    }]
    }) : jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "RestrictedAccess"
      Effect = "Allow"
      Principal = {
        AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
      }
      Action = [
        "sqs:SendMessage",
        "sqs:ReceiveMessage",
        "sqs:DeleteMessage",
        "sqs:GetQueueAttributes"
      ]
      Resource = aws_sqs_queue.events.arn
    }]
  })
}

# DynamoDB table for event storage

resource "aws_dynamodb_table" "events" {
  name         = "${var.project_name}-events"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "eventId"

  attribute {
    name = "eventId"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_observability_key_arn
  }

  tags = {
    Name = "${var.project_name}-events-table"
  }
}

# Lambda event processor

data "archive_file" "event_processor" {
  type        = "zip"
  source_file = "${path.module}/../../../lambda/event-processor/index.py"
  output_path = "${path.module}/../../../lambda/event-processor/index.zip"
}

resource "aws_iam_role" "event_lambda" {
  name_prefix = "${var.project_name}-event-lambda-"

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
    Name = "${var.project_name}-event-lambda-role"
  }
}

resource "aws_cloudwatch_log_group" "event_lambda" {
  name              = "/aws/lambda/${var.project_name}-event-processor"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-event-lambda-logs"
  }
}

resource "aws_iam_role_policy" "event_lambda_logs" {
  name_prefix = "${var.project_name}-event-lambda-logs-"
  role        = aws_iam_role.event_lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AllowCloudWatchLogs"
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "${aws_cloudwatch_log_group.event_lambda.arn}:*"
    }]
  })
}

resource "aws_iam_role_policy" "event_lambda" {
  name_prefix = "${var.project_name}-event-lambda-"
  role        = aws_iam_role.event_lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SQSAccess"
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = aws_sqs_queue.events.arn
      },
      {
        Sid    = "DynamoDBAccess"
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem"
        ]
        Resource = aws_dynamodb_table.events.arn
      },
      {
        Sid    = "KMSDecrypt"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]
        Resource = var.kms_observability_key_arn
      },
      {
        Sid    = "DLQAccess"
        Effect = "Allow"
        Action = [
          "sqs:SendMessage"
        ]
        Resource = aws_sqs_queue.event_processor_dlq.arn
      }
    ]
  })
}

resource "aws_sqs_queue" "event_processor_dlq" {
  name              = "${var.project_name}-event-processor-dlq"
  kms_master_key_id = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-event-processor-dlq"
  }
}

resource "aws_lambda_function" "event_processor" {
  function_name                  = "${var.project_name}-event-processor"
  role                           = aws_iam_role.event_lambda.arn
  handler                        = "index.handler"
  runtime                        = "python3.12"
  filename                       = data.archive_file.event_processor.output_path
  source_code_hash               = data.archive_file.event_processor.output_base64sha256
  timeout                        = 30
  memory_size                    = 128
  reserved_concurrent_executions = var.drift_lambda_zero_concurrency ? 0 : -1
  kms_key_arn                    = var.kms_observability_key_arn

  dead_letter_config {
    target_arn = aws_sqs_queue.event_processor_dlq.arn
  }

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.events.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.event_lambda]

  tags = {
    Name = "${var.project_name}-event-processor"
  }
}

# SQS → Lambda trigger

resource "aws_lambda_event_source_mapping" "sqs" {
  event_source_arn = aws_sqs_queue.events.arn
  function_name    = aws_lambda_function.event_processor.arn
  batch_size       = 10
  enabled          = true
}

# API Gateway HTTP API — simple event ingestion endpoint

resource "aws_apigatewayv2_api" "events" {
  name          = "${var.project_name}-events-api"
  protocol_type = "HTTP"
  description   = "Regresso event ingestion API"

  tags = {
    Name = "${var.project_name}-events-api"
  }
}

resource "aws_cloudwatch_log_group" "events_api" {
  name              = "/${var.project_name}/events-api"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-events-api-logs"
  }
}

resource "aws_apigatewayv2_stage" "events" {
  api_id      = aws_apigatewayv2_api.events.id
  name        = "prod"
  auto_deploy = true

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.events_api.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      requestTime    = "$context.requestTime"
      httpMethod     = "$context.httpMethod"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
      protocol       = "$context.protocol"
      responseLength = "$context.responseLength"
    })
  }

  tags = {
    Name = "${var.project_name}-events-api-stage"
  }
}

resource "aws_iam_role" "apigw_sqs" {
  name_prefix = "${var.project_name}-apigw-sqs-"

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
    Name = "${var.project_name}-apigw-sqs-role"
  }
}

resource "aws_iam_role_policy" "apigw_sqs" {
  name_prefix = "${var.project_name}-apigw-sqs-"
  role        = aws_iam_role.apigw_sqs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "sqs:SendMessage"
      Resource = aws_sqs_queue.events.arn
    }]
  })
}

resource "aws_apigatewayv2_integration" "sqs" {
  api_id                 = aws_apigatewayv2_api.events.id
  integration_type       = "AWS_PROXY"
  integration_subtype    = "SQS-SendMessage"
  credentials_arn        = aws_iam_role.apigw_sqs.arn
  payload_format_version = "1.0"

  request_parameters = {
    "QueueUrl"    = aws_sqs_queue.events.url
    "MessageBody" = "$request.body"
  }
}

resource "aws_apigatewayv2_route" "events" {
  api_id             = aws_apigatewayv2_api.events.id
  route_key          = "POST /events"
  target             = "integrations/${aws_apigatewayv2_integration.sqs.id}"
  authorization_type = "AWS_IAM"
}
