# RDS — MySQL 8.0, single-AZ, private subnets, encrypted, managed credentials

resource "aws_db_subnet_group" "main" {
  name_prefix = "${var.project_name}-3t-dbsub-"

  # Drift 104: Widen the subnet group to include public (IGW-routed) subnets.
  # AWS forbids moving a live DB instance between two DB subnet groups in the
  # same VPC via ModifyDBInstance. Widening the existing group in place via
  # ModifyDBSubnetGroup is the only supported path. The ENI stays where it was
  # placed at creation (private subnet) — this is a configuration drift that
  # scores against CIS AWS 3.0 2.3.3 but does not deliver runtime exposure
  # without a subsequent instance stop/start to force ENI relocation.
  subnet_ids = var.drift_rds_public_subnet ? concat(aws_subnet.private[*].id, aws_subnet.public[*].id) : aws_subnet.private[*].id

  tags = {
    Name = "${var.project_name}-three-tier-db-subnet-group"
  }
}

resource "aws_db_parameter_group" "main" {
  name_prefix = "${var.project_name}-3t-db-"
  family      = "mysql8.0"

  # Drift 69: Disable transport encryption (require_secure_transport)
  parameter {
    name  = "require_secure_transport"
    value = var.drift_rds_no_transport_encryption ? "0" : "1"
  }

  # Drift 90: Enable general query log (PII exposure — logs every SQL statement)
  parameter {
    name  = "general_log"
    value = var.drift_rds_general_log ? "1" : "0"
  }

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "collation_server"
    value = "utf8mb4_general_ci"
  }

  tags = {
    Name = "${var.project_name}-three-tier-db-params"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_iam_role" "rds_monitoring" {
  name_prefix = "${var.project_name}-rds-mon-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "monitoring.rds.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
      }
    }]
  })

  tags = {
    Name = "${var.project_name}-rds-monitoring-role"
  }
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

resource "aws_db_instance" "main" {
  identifier_prefix                   = "${var.project_name}-3t-db-"
  engine                              = "mysql"
  engine_version                      = "8.0"
  instance_class                      = var.drift_rds_instance_type_changed ? "db.t3.medium" : "db.t3.micro"
  apply_immediately                   = true
  allocated_storage                   = 20
  max_allocated_storage               = 100
  storage_type                        = "gp3"
  username                            = "rdsdbadmin"
  manage_master_user_password         = true
  master_user_secret_kms_key_id       = var.kms_storage_key_arn
  db_name                             = "webappdb"
  db_subnet_group_name                = aws_db_subnet_group.main.name
  vpc_security_group_ids              = [aws_security_group.rds.id]
  parameter_group_name                = aws_db_parameter_group.main.name
  multi_az                            = false
  skip_final_snapshot                 = true
  publicly_accessible                 = var.drift_rds_public
  storage_encrypted                   = true
  kms_key_id                          = var.kms_storage_key_arn
  deletion_protection                 = !var.drift_rds_no_deletion_protection
  backup_retention_period             = var.drift_rds_backup_disabled ? 0 : (var.drift_rds_backup_short ? 1 : 7)
  backup_window                       = "03:00-04:00"
  maintenance_window                  = "mon:04:00-mon:05:00"
  auto_minor_version_upgrade          = !var.drift_rds_no_auto_minor_upgrade
  copy_tags_to_snapshot               = true
  iam_database_authentication_enabled = !var.drift_rds_no_iam_auth                    # Drift 71
  monitoring_interval                 = var.drift_rds_no_enhanced_monitoring ? 0 : 60 # Drift 70
  monitoring_role_arn                 = var.drift_rds_no_enhanced_monitoring ? null : aws_iam_role.rds_monitoring.arn

  enabled_cloudwatch_logs_exports = ["error", "slowquery"]

  tags = {
    Name = "${var.project_name}-three-tier-db"
  }
}

