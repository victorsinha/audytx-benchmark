# ASG + Launch Template — AL2023, IMDSv2, encrypted EBS, instance profile, PHP app

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_launch_template" "main" {
  name_prefix = "${var.project_name}-lt-"

  image_id      = data.aws_ami.al2023.id
  instance_type = "t3.micro"
  ebs_optimized = true

  # Ensure each new version becomes the default — critical for drift #16
  # so that the unencrypted version is the default (not just $Latest)
  update_default_version = true

  # Drift #73: Remove IAM instance profile from launch template
  dynamic "iam_instance_profile" {
    for_each = var.drift_ec2_no_iam_role ? [] : [1]
    content {
      name = aws_iam_instance_profile.ec2.name
    }
  }

  network_interfaces {
    associate_public_ip_address = var.drift_ec2_public_ip
    security_groups = var.drift_ec2_default_sg_attached ? [
      aws_security_group.ec2.id,
      aws_default_security_group.default.id
    ] : [aws_security_group.ec2.id]
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  monitoring {
    enabled = true
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 8
      volume_type           = "gp3"
      encrypted             = !var.drift_ebs_unencrypted
      kms_key_id            = var.kms_compute_key_arn
      delete_on_termination = true
    }
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    rds_endpoint  = aws_db_instance.main.address
    rds_port      = aws_db_instance.main.port
    db_name       = "webappdb"
    db_secret_arn = aws_db_instance.main.master_user_secret[0].secret_arn
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name    = "${var.project_name}-asg-instance"
      Project = var.project_name
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name    = "${var.project_name}-asg-volume"
      Project = var.project_name
    }
  }

  tags = {
    Name = "${var.project_name}-launch-template"
  }
}

# Drift #74: Launch configuration (legacy — no IMDSv2 enforcement)
resource "aws_launch_configuration" "legacy" {
  count = var.drift_asg_no_launch_template ? 1 : 0

  name_prefix       = "${var.project_name}-lc-"
  image_id          = data.aws_ami.al2023.id
  instance_type     = "t3.micro"
  security_groups   = [aws_security_group.ec2.id]
  ebs_optimized     = true
  enable_monitoring = true

  iam_instance_profile = var.drift_ec2_no_iam_role ? null : aws_iam_instance_profile.ec2.name

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = !var.drift_ebs_unencrypted
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "main" {
  name_prefix         = "${var.project_name}-asg-"
  min_size            = 1
  max_size            = 1
  desired_capacity    = 1
  vpc_zone_identifier = aws_subnet.private[*].id
  target_group_arns   = [aws_lb_target_group.main.arn]
  health_check_type   = "ELB"

  health_check_grace_period = 300
  capacity_rebalance        = true

  # Drift #74: Use launch configuration instead of launch template
  dynamic "launch_template" {
    for_each = var.drift_asg_no_launch_template ? [] : [1]
    content {
      id      = aws_launch_template.main.id
      version = aws_launch_template.main.latest_version
    }
  }

  launch_configuration = var.drift_asg_no_launch_template ? aws_launch_configuration.legacy[0].name : null

  instance_refresh {
    strategy = "Rolling"
    preferences {
      # Lab: 0 allows faster updates by replacing all instances at once.
      # Production: use 50+ to maintain availability during rolling updates.
      min_healthy_percentage = 0
      instance_warmup        = 300
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-asg"
    propagate_at_launch = false
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }
}

# CPU target tracking — demonstrates auto-scaling best practice

resource "aws_autoscaling_policy" "target_tracking_cpu" {
  name                   = "${var.project_name}-cpu-target-tracking"
  autoscaling_group_name = aws_autoscaling_group.main.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 60.0
  }
}
