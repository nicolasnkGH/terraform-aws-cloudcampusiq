# =============================================================================
# EC2 Module - Application Tier
# Deploy EC2 instances with Auto Scaling Group behind ALB
# =============================================================================

# Data source for Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2023-ami-*hvm-*-x86_64-gp3"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Security Group for EC2 instances - allows traffic from ALB only
resource "aws_security_group" "ec2" {
  name        = "${var.environment}-cloudcampusiq-ec2-sg"
  description = "Allow HTTP traffic from ALB and outbound internet via NAT"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = var.alb_security_group_ids
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.environment}-cloudcampusiq-ec2-sg"
  }
}

# Launch Template for EC2 instances in Auto Scaling Group
resource "aws_launch_template" "ec2" {
  name          = "${var.environment}-cloudcampusiq-launch-template"
  description   = "Launch template for CloudCampusIQ web application"
  image_id      = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type

  iam_instance_profile {
    arn = aws_iam_instance_profile.ec2_profile.arn
  }

  vpc_security_group_ids = [aws_security_group.ec2.id]

  user_data = base64encode(var.user_data_script)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.environment}-cloudcampusiq-ec2"
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 required for security
    http_protocol_ipv6          = false
    instance_metadata_tags      = "disabled"
    http_put_response_hop_limit = 1
  }

  lifecycle {
    create_before_destroy = true
  }
}

# IAM Instance Profile for EC2 role attachment
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.environment}-cloudcampusiq-ec2-profile"
  role = var.ec2_role_name
}

# Application Load Balancer
resource "aws_lb" "alb" {
  name               = "${var.environment}-cloudcampusiq-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids

  enable_deletion_protection = true

  tags = {
    Name = "${var.environment}-cloudcampusiq-alb"
  }
}

# Security Group for ALB - allows HTTPS from CloudFront
resource "aws_security_group" "alb" {
  name        = "${var.environment}-cloudcampusiq-alb-sg"
  description = "Allow HTTPS traffic from CloudFront and health checks"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = var.alb_security_group_ids
  }

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = var.alb_security_group_ids
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.environment}-cloudcampusiq-alb-sg"
  }
}

# Listener for HTTPS (port 443) - forwards to target group
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"

  certificate_arn = var.cloudfront_certificate_arn # Will be set to ALB cert or CloudFront cert ARN

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.ec2.arn
  }
}

# Listener for HTTP (port 80) - redirect to HTTPS
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

# Target Group for EC2 instances
resource "aws_lb_target_group" "ec2" {
  name     = "${var.environment}-cloudcampusiq-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    path                = "/"
    matcher             = "200"
    port                = "traffic-port"
  }

  tags = {
    Name = "${var.environment}-cloudcampusiq-tg"
  }
}

# Auto Scaling Group
resource "aws_autoscaling_group" "ec2" {
  name                 = "${var.environment}-cloudcampusiq-asg"
  vpc_zone_identifier  = var.private_subnet_ids
  launch_template {
    id      = aws_launch_template.ec2.id
    version = "$Latest"
  }

  min_size             = var.min_instance_count
  max_size             = var.max_instance_count
  desired_capacity     = 1
  health_check_type    = "elb"
  health_check_grace_period = 300

  tag {
    key                 = "Name"
    value               = "${var.environment}-cloudcampusiq-ec2"
    propagate_at_launch = true
  }

  tag {
    key                 = "Type"
    value               = "application"
    propagate_at_launch = true
  }

  dynamic "target_group" {
    for_each = [aws_lb_target_group.ec2.arn]
    content {
      arn                = target_group.value
      initial_lifecycle = "Warm"
    }
  }
}
