# =============================================================================
# RDS Module - Database Tier
# MySQL RDS instance with Multi-AZ deployment for high availability
# =============================================================================

# Security Group for RDS - allows access from EC2 instances only
resource "aws_security_group" "rds" {
  name        = "${var.environment}-cloudcampusiq-rds-sg"
  description = "Allow MySQL access from EC2 instances only"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = var.ec2_security_group_ids
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.environment}-cloudcampusiq-rds-sg"
  }
}

# Database Subnet Group for Multi-AZ deployment
resource "aws_db_subnet_group" "main" {
  name        = "${var.environment}-cloudcampusiq-db-subnet-group"
  description = "Database subnet group for Multi-AZ RDS deployment"
  subnet_ids  = var.database_subnet_ids

  tags = {
    Name = "${var.environment}-cloudcampusiq-db-subnet-group"
  }
}

# RDS Instance (MySQL)
resource "aws_db_instance" "main" {
  identifier              = var.db_identifier
  engine                  = var.db_engine
  engine_version          = var.db_engine_version
  instance_class          = var.db_instance_class
  allocated_storage       = var.allocated_storage
  max_allocated_storage   = var.max_allocated_storage
  storage_type            = "gp2"
  storage_encrypted       = true
  kms_key_id              = var.kms_key_id
  db_name                 = var.db_name
  username                = var.db_username
  password                = var.db_password
  parameter_group_name    = aws_db_parameter_group.mysql.name
  db_subnet_group_name    = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  multi_az               = true # Multi-AZ for high availability and automatic failover
  publicly_accessible    = false
  deletion_protection    = true
  skip_final_snapshot    = false
  final_snapshot_identifier = "${var.db_identifier}-final-snapshot"

  backup_retention_period = var.backup_retention_period
  backup_window          = "03:00-04:00"
  maintenance_window     = "Mon:04:00-Mon:05:00"

  auto_minor_version_upgrade = true
  performance_insights_enabled = true
  iam_database_authentication_enabled = false

  tags = {
    Name = "${var.environment}-cloudcampusiq-rds"
  }
}

# DB Parameter Group for MySQL customization
resource "aws_db_parameter_group" "mysql" {
  name        = "${var.environment}-cloudcampusiq-mysql-param-group"
  family      = var.parameter_family
  description = "MySQL parameter group for CloudCampusIQ"

  parameter {
    name  = "max_connections"
    value = "150"
  }

  parameter {
    name  = "wait_timeout"
    value = "28800"
  }

  parameter {
    name  = "interactive_timeout"
    value = "28800"
  }

  tags = {
    Name = "${var.environment}-cloudcampusiq-mysql-param-group"
  }
}
