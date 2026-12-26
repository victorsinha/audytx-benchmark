output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.static.id
}

output "cloudfront_distribution_arn" {
  value = aws_cloudfront_distribution.static.arn
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.static.domain_name
}

output "api_gateway_rest_api_id" {
  value = aws_api_gateway_rest_api.main.id
}

output "api_gateway_root_resource_id" {
  value = aws_api_gateway_rest_api.main.root_resource_id
}

output "api_gateway_proxy_resource_id" {
  value = aws_api_gateway_resource.proxy.id
}

output "api_gateway_rest_api_name" {
  value = aws_api_gateway_rest_api.main.name
}

output "api_gateway_stage_name" {
  value = aws_api_gateway_stage.main.stage_name
}

output "api_gateway_invoke_url" {
  value = aws_api_gateway_stage.main.invoke_url
}

output "lambda_function_name" {
  value = aws_lambda_function.api.function_name
}

output "lambda_function_arn" {
  value = aws_lambda_function.api.arn
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.serverless.name
}

output "dynamodb_table_arn" {
  value = aws_dynamodb_table.serverless.arn
}

output "s3_static_bucket_id" {
  value = aws_s3_bucket.static.id
}

output "apigw_log_group_arn" {
  value = aws_cloudwatch_log_group.apigw.arn
}

output "waf_web_acl_arn" {
  value = aws_wafv2_web_acl.cloudfront.arn
}

output "waf_web_acl_id" {
  value = aws_wafv2_web_acl.cloudfront.id
}

output "waf_log_group_arn" {
  value = aws_cloudwatch_log_group.waf.arn
}
