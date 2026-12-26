# Account-level security settings

# IAM password policy — CIS-aligned, weakened when drift is enabled
resource "aws_iam_account_password_policy" "strict" {
  minimum_password_length        = var.drift_iam_weak_password ? 7 : 14
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = !var.drift_iam_weak_password
  allow_users_to_change_password = true
  max_password_age               = 90
  password_reuse_prevention      = 24
}

# S3 Account-level Block Public Access
resource "aws_s3_account_public_access_block" "account" {
  block_public_acls       = !(var.drift_s3_acl_public || var.drift_s3_public_policy)
  block_public_policy     = !(var.drift_s3_acl_public || var.drift_s3_public_policy)
  ignore_public_acls      = !(var.drift_s3_acl_public || var.drift_s3_public_policy)
  restrict_public_buckets = !(var.drift_s3_acl_public || var.drift_s3_public_policy)
}

# EBS encryption by default — toggleable for drift
resource "aws_ebs_encryption_by_default" "enabled" {
  enabled = !(var.drift_ebs_encryption_default || var.drift_ebs_unencrypted)
}

# EBS default KMS key — toggleable for drift (reset removes CMK, falling back to AWS-managed)
resource "aws_ebs_default_kms_key" "project" {
  count   = var.drift_ebs_default_kms_reset ? 0 : 1
  key_arn = aws_kms_key.compute.arn
}

# IMDSv2 required for all new instances — toggleable for drift
resource "aws_ec2_instance_metadata_defaults" "imdsv2" {
  http_tokens                 = var.drift_ec2_imdsv1 ? "optional" : "required"
  http_put_response_hop_limit = 1
}

# Block public AMI sharing — toggleable for drift
resource "aws_ec2_image_block_public_access" "block" {
  state = var.drift_ami_public_sharing ? "unblocked" : "block-new-sharing"
}

# Block public EBS snapshot sharing — toggleable for drift
# AWS API requires DisableSnapshotBlockPublicAccess (separate op) to unblock,
# so we use local-exec to call it when drift is enabled.
resource "aws_ebs_snapshot_block_public_access" "block" {
  count = var.drift_ebs_snapshot_public ? 0 : 1
  state = "block-all-sharing"
}

resource "terraform_data" "ebs_snapshot_unblock" {
  count = var.drift_ebs_snapshot_public ? 1 : 0

  provisioner "local-exec" {
    command = "for i in 1 2 3 4 5; do sleep $((i * 5)) && aws ec2 disable-snapshot-block-public-access --region ${data.aws_region.current.name} && exit 0; echo \"Attempt $i failed, retrying...\"; done; exit 1"
  }
}

# EC2 Serial Console — disabled by default, toggleable for drift
resource "aws_ec2_serial_console_access" "main" {
  enabled = var.drift_serial_console_enabled
}

# EMR Block Public Access — account-level, toggleable for drift
resource "aws_emr_block_public_access_configuration" "block" {
  block_public_security_group_rules = !var.drift_emr_public_access

  permitted_public_security_group_rule_range {
    min_range = 22
    max_range = 22
  }
}

# Security Alternate Contact — toggleable for drift
resource "aws_account_alternate_contact" "security" {
  count = var.drift_security_contact_removed ? 0 : 1

  alternate_contact_type = "SECURITY"
  name                   = "${var.project_name} Security Team"
  title                  = "Security Operations Lead"
  email_address          = "security@${var.project_name}-labs.io"
  phone_number           = "+15550100"
}

# Cost Anomaly Detection — alerts to the shared SNS topic
resource "aws_ce_anomaly_monitor" "main" {
  name              = "${var.project_name}-cost-monitor"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}

resource "aws_ce_anomaly_subscription" "main" {
  name      = "${var.project_name}-cost-alerts"
  frequency = "IMMEDIATE"

  monitor_arn_list = [aws_ce_anomaly_monitor.main.arn]

  threshold_expression {
    dimension {
      key           = "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
      match_options = ["GREATER_THAN_OR_EQUAL"]
      values        = [var.drift_cost_anomaly_disabled ? "999999" : "10"]
    }
  }

  subscriber {
    type    = "SNS"
    address = aws_sns_topic.main.arn
  }
}
