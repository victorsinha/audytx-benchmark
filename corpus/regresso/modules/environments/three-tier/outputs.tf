# VPC

output "vpc_id" {
  value = aws_vpc.main.id
}

output "vpc_arn" {
  value = aws_vpc.main.arn
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

# Security groups

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "ec2_security_group_id" {
  value = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  value = aws_security_group.rds.id
}

output "default_security_group_id" {
  value = aws_default_security_group.default.id
}

# ALB

output "alb_arn" {
  value = aws_lb.main.arn
}

output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "alb_https_listener_arn" {
  value = aws_lb_listener.https.arn
}

# ASG + Launch Template

output "asg_name" {
  value = aws_autoscaling_group.main.name
}

output "launch_template_id" {
  value = aws_launch_template.main.id
}

output "launch_template_name" {
  value = aws_launch_template.main.name
}

# RDS

output "rds_instance_id" {
  value = aws_db_instance.main.identifier
}

output "rds_instance_arn" {
  value = aws_db_instance.main.arn
}

output "rds_endpoint" {
  value = aws_db_instance.main.endpoint
}

# Flow logs

output "flow_log_group_arn" {
  value = aws_cloudwatch_log_group.flow_logs.arn
}

output "flow_log_group_name" {
  value = aws_cloudwatch_log_group.flow_logs.name
}

output "flow_log_role_arn" {
  value = aws_iam_role.flow_logs.arn
}

# S3

output "s3_assets_bucket_id" {
  value = aws_s3_bucket.assets.id
}

output "s3_assets_bucket_arn" {
  value = aws_s3_bucket.assets.arn
}

# RDS secrets

output "rds_master_user_secret_arn" {
  value = nonsensitive(aws_db_instance.main.master_user_secret[0].secret_arn)
}

# SSM

output "ssm_session_document_name" {
  value = aws_ssm_document.session_manager.name
}

# NAT gateway

output "private_route_table_id" {
  value = aws_route_table.private.id
}

output "nat_gateway_id" {
  value = var.enable_nat_gateway ? aws_nat_gateway.main[0].id : ""
}

# Network ACL

output "private_nacl_id" {
  value = aws_network_acl.private.id
}

# Alarm names

output "alarm_names" {
  value = [
    aws_cloudwatch_metric_alarm.alb_high_5xx.alarm_name,
    aws_cloudwatch_metric_alarm.asg_cpu_high.alarm_name,
    aws_cloudwatch_metric_alarm.rds_cpu_high.alarm_name,
    aws_cloudwatch_metric_alarm.rds_low_storage.alarm_name,
  ]
}

# RDS parameter group

output "rds_parameter_group_name" {
  value = aws_db_parameter_group.main.name
}

output "rds_monitoring_role_arn" {
  value = aws_iam_role.rds_monitoring.arn
}

output "rds_event_subscription_name" {
  value = "${var.project_name}-three-tier-rds-events"
}

# EC2 instance profile

output "ec2_instance_profile_name" {
  value = aws_iam_instance_profile.ec2.name
}

output "ec2_role_name" {
  value = aws_iam_role.ec2.name
}

output "ec2_role_arn" {
  value = aws_iam_role.ec2.arn
}

# VPC endpoint

output "s3_vpc_endpoint_id" {
  value = aws_vpc_endpoint.s3.id
}
