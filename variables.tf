# =============================================================================
# CloudCampusIQ - Variable Definitions
# =============================================================================

variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

# VPC Configuration
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# Subnet Configuration
variable "public_subnet_1_cidr" {
  description = "CIDR block for public subnet in AZ 1"
  type        = string
  default     = "10.0.1.0/24"
}

variable "public_subnet_2_cidr" {
  description = "CIDR block for public subnet in AZ 2"
  type        = string
  default     = "10.0.2.0/24"
}

variable "private_subnet_1_cidr" {
  description = "CIDR block for private subnet in AZ 1"
  type        = string
  default     = "10.0.11.0/24"
}

variable "private_subnet_2_cidr" {
  description = "CIDR block for private subnet in AZ 2"
  type        = string
  default     = "10.0.12.0/24"
}

variable "database_subnet_1_cidr" {
  description = "CIDR block for database subnet in AZ 1"
  type        = string
  default     = "10.0.21.0/24"
}

variable "database_subnet_2_cidr" {
  description = "CIDR block for database subnet in AZ 2"
  type        = string
  default     = "10.0.22.0/24"
}

# EC2 Configuration
variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro" # Free tier eligible
}

variable "min_instance_count" {
  description = "Minimum number of EC2 instances in ASG"
  type        = number
  default     = 1
}

variable "max_instance_count" {
  description = "Maximum number of EC2 instances in ASG"
  type        = number
  default     = 3
}

# SSM Document for installing Apache/PHP
variable "user_data_template" {
  description = "User data script to install and configure Apache/PHP"
  type        = string
  default     = <<-EOT
      #!/bin/bash
      yum update -y
      yum install -y httpd php php-pdo php-mysqlnd
      systemctl start httpd
      systemctl enable httpd
      echo '<?php phpinfo(); ?>' > /var/www/html/index.php
      EOT
}

# RDS Configuration
variable "db_instance_identifier" {
  description = "RDS database instance identifier"
  type        = string
  default     = "cloudcampusiq-db"
}

variable "db_engine" {
  description = "RDS engine type"
  type        = string
  default     = "mysql"
}

variable "db_instance_class" {
  description = "RDS instance class (t3.micro is free tier eligible)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Allocated storage in GB"
  type        = number
  default     = 20
}

variable "db_username" {
  description = "Master username for RDS (should be from secrets)"
  type        = string
  sensitive   = true
  default     = "cloudcampus_admin"
}

variable "db_password" {
  description = "Master password for RDS (should be from secrets)"
  type        = string
  sensitive   = true
  default     = "ChangeThisPassword123!"
}

# S3 Bucket Configuration
variable "s3_bucket_name" {
  description = "Name for the S3 bucket storing course materials"
  type        = string
  default     = "course-materials-cloudcampusiq"
}

# Security
variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into EC2 instances (use your IP)"
  type        = string
  default     = "0.0.0.0/0" # Restrict to your IP in production
}
