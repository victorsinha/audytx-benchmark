output "lambda_function_arn" {
  value = aws_lambda_function.drift_detector.arn
}

output "lambda_function_name" {
  value = aws_lambda_function.drift_detector.function_name
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.drift_detector.name
}
