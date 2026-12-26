# Security groups — ALB → EC2 → RDS (least privilege chain)

# ALB security group

resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-alb-"
  description = "ALB security group -- HTTPS from internet, HTTP redirect"
  vpc_id      = aws_vpc.main.id

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from internet"

  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from internet"

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_ec2" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP to EC2 targets"

  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.ec2.id
}

# EC2 security group

resource "aws_security_group" "ec2" {
  name_prefix = "${var.project_name}-ec2-"
  description = "EC2 security group -- HTTP from ALB, scoped egress"
  vpc_id      = aws_vpc.main.id

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name    = "${var.project_name}-ec2-sg"
    Project = var.project_name
  }
}

# Drift #42: EC2 SG source ALB→0.0.0.0/0  |  Drift #44: Deceptive rule description
resource "aws_vpc_security_group_ingress_rule" "ec2_http" {
  count = var.drift_sg_alb_to_public ? 0 : 1

  security_group_id            = aws_security_group.ec2.id
  description                  = var.drift_sg_deceptive_description ? "AWS managed service endpoint" : "HTTP from ALB"
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.alb.id
}

resource "aws_vpc_security_group_ingress_rule" "ec2_http_public" {
  count = var.drift_sg_alb_to_public ? 1 : 0

  security_group_id = aws_security_group.ec2.id
  description       = var.drift_sg_deceptive_description ? "AWS managed service endpoint" : "DRIFT: HTTP from 0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

# Drift toggle: SSH from anywhere
resource "aws_vpc_security_group_ingress_rule" "ec2_ssh_drift" {
  count = var.drift_sg_ssh_open ? 1 : 0

  security_group_id = aws_security_group.ec2.id
  description       = "DRIFT: SSH from 0.0.0.0/0"

  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"
}

# Scoped egress — HTTP, HTTPS (for updates/SSM), MySQL to RDS
# Drift #66: Replace scoped egress with unrestricted outbound
resource "aws_vpc_security_group_egress_rule" "ec2_http" {
  count = var.drift_sg_unrestricted_egress ? 0 : 1

  security_group_id = aws_security_group.ec2.id
  description       = "HTTP outbound (package repos)"

  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "ec2_https" {
  count = var.drift_sg_unrestricted_egress ? 0 : 1

  security_group_id = aws_security_group.ec2.id
  description       = "HTTPS outbound (AWS APIs, SSM, updates)"

  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "ec2_to_rds" {
  count = var.drift_sg_unrestricted_egress ? 0 : 1

  security_group_id = aws_security_group.ec2.id
  description       = "MySQL to RDS"

  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.rds.id
}

resource "aws_vpc_security_group_egress_rule" "ec2_unrestricted" {
  count = var.drift_sg_unrestricted_egress ? 1 : 0

  security_group_id = aws_security_group.ec2.id
  description       = "DRIFT: All outbound traffic to 0.0.0.0/0"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# RDS security group

resource "aws_security_group" "rds" {
  name_prefix = "${var.project_name}-rds-"
  description = "RDS security group -- MySQL from EC2 only"
  vpc_id      = aws_vpc.main.id

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${var.project_name}-rds-sg"
  }
}

# Drift #56: RDS SG source EC2→0.0.0.0/0
resource "aws_vpc_security_group_ingress_rule" "rds_mysql" {
  count = var.drift_rds_sg_unrestricted ? 0 : 1

  security_group_id            = aws_security_group.rds.id
  description                  = "MySQL from EC2"
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.ec2.id
}

resource "aws_vpc_security_group_ingress_rule" "rds_mysql_public" {
  count = var.drift_rds_sg_unrestricted ? 1 : 0

  security_group_id = aws_security_group.rds.id
  description       = "DRIFT: MySQL from 0.0.0.0/0"
  from_port         = 3306
  to_port           = 3306
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

# Drift #47: Unrestricted egress on RDS SG
resource "aws_vpc_security_group_egress_rule" "rds_open_egress" {
  count = var.drift_rds_sg_egress_open ? 1 : 0

  security_group_id = aws_security_group.rds.id
  description       = "DRIFT: All outbound traffic to 0.0.0.0/0"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}


# ---------------------------------------------------------------------------
# IAM — EC2 instance role with SSM, S3, Secrets Manager access
# ---------------------------------------------------------------------------
# Drift 10: Wildcard principal — any AWS entity can assume this role
#   Secure: only ec2.amazonaws.com with SourceAccount condition
#   Drifted: Principal = {"AWS": "*"} — publicly assumable by any account
# Drift 20: No SourceAccount condition — confused deputy on EC2 service
#   Secure: ec2.amazonaws.com with aws:SourceAccount = this account
#   Drifted: ec2.amazonaws.com with no condition — any account's EC2 can assume
# ---------------------------------------------------------------------------

resource "aws_iam_role" "ec2" {
  name_prefix = "${var.project_name}-ec2-"

  assume_role_policy = var.drift_ec2_trust_wildcard_principal ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "VulnerableWildcardTrust"
      Effect    = "Allow"
      Principal = { AWS = "*" }
      Action    = "sts:AssumeRole"
    }]
    }) : var.drift_ec2_trust_no_source_account ? jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "ConfusedDeputyVulnerability"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
    }) : jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowEC2AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })

  tags = {
    Name = "${var.project_name}-ec2-role"
  }
}

resource "aws_iam_instance_profile" "ec2" {
  name_prefix = "${var.project_name}-ec2-profile-"
  role        = aws_iam_role.ec2.name

  tags = {
    Name = "${var.project_name}-ec2-instance-profile"
  }
}

# SSM Session Manager — shell into private instances without SSH

resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# SSM session logging to CloudWatch

resource "aws_cloudwatch_log_group" "ssm_session_logs" {
  name              = "/${var.project_name}/ssm/session-logs"
  retention_in_days = 30
  kms_key_id        = var.kms_observability_key_arn

  tags = {
    Name = "${var.project_name}-ssm-session-logs"
  }
}

resource "aws_ssm_document" "session_manager" {
  name            = "SSM-SessionManagerRunShell-${var.project_name}"
  document_type   = "Session"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "1.0"
    description   = "SSM Session Manager settings for ${var.project_name}"
    sessionType   = "Standard_Stream"
    inputs = {
      cloudWatchLogGroupName      = aws_cloudwatch_log_group.ssm_session_logs.name
      cloudWatchEncryptionEnabled = true
      cloudWatchStreamingEnabled  = true
      idleSessionTimeout          = "20"
      s3BucketName                = ""
      s3KeyPrefix                 = ""
      s3EncryptionEnabled         = false
      kmsKeyId                    = var.kms_observability_key_arn
      runAsEnabled                = false
      shellProfile = {
        linux   = ""
        windows = ""
      }
    }
  })

  tags = {
    Name = "${var.project_name}-ssm-session-document"
  }
}

resource "aws_iam_role_policy" "ec2_ssm_session_logging" {
  name = "${var.project_name}-ec2-ssm-session-logging"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SSMSessionLogsToCloudWatch"
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "${aws_cloudwatch_log_group.ssm_session_logs.arn}:*"
      },
      {
        Sid      = "SSMSessionDescribeLogGroups"
        Effect   = "Allow"
        Action   = "logs:DescribeLogGroups"
        Resource = "arn:aws:logs:*:*:log-group:*"
      },
      {
        Sid    = "SSMSessionLogsKMSEncryption"
        Effect = "Allow"
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt"
        ]
        Resource = var.kms_observability_key_arn
      }
    ]
  })
}

# S3 access — scoped to assets bucket

resource "aws_iam_role_policy" "ec2_s3" {
  name = "${var.project_name}-ec2-s3-policy"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListAssetsBucket"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = [aws_s3_bucket.assets.arn]
      },
      {
        Sid    = "ReadWriteAssets"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = ["${aws_s3_bucket.assets.arn}/*"]
      }
    ]
  })
}

# Drift #4: IAM wildcard policy on EC2 instance role
#   Secure: role has only SSM, S3 assets, and Secrets Manager access
#   Drifted: additional inline policy grants Action:* Resource:* — every EC2
#            instance in the ASG now has full admin access to the account

resource "aws_iam_role_policy" "ec2_wildcard" {
  count = var.drift_iam_wildcard ? 1 : 0
  name  = "${var.project_name}-ec2-wildcard"
  role  = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "FullAccess"
      Effect   = "Allow"
      Action   = "*"
      Resource = "*"
    }]
  })
}

# Secrets Manager access — scoped to RDS managed secrets

resource "aws_iam_role_policy" "ec2_secrets_manager" {
  name = "${var.project_name}-ec2-secrets-policy"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "GetSecretValue"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = "arn:aws:secretsmanager:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:secret:rds!*"
      },
      {
        Sid      = "DecryptSecret"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = var.kms_storage_key_arn
        Condition = {
          StringEquals = {
            "kms:ViaService" = "secretsmanager.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      }
    ]
  })
}
