output "sqs_queue_url" {
  value = aws_sqs_queue.events.url
}

output "sqs_queue_arn" {
  value = aws_sqs_queue.events.arn
}

output "sqs_queue_name" {
  value = aws_sqs_queue.events.name
}

output "sqs_dlq_arn" {
  value = aws_sqs_queue.dlq.arn
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.events.name
}

output "event_processor_function_name" {
  value = aws_lambda_function.event_processor.function_name
}

output "events_api_endpoint" {
  value = aws_apigatewayv2_stage.events.invoke_url
}

output "event_processor_function_arn" {
  value = aws_lambda_function.event_processor.arn
}
