# EC2 Module Variables

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where resources will be deployed"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for ALB"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for EC2 instances"
  type        = list(string)
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "min_instance_count" {
  description = "Minimum number of EC2 instances"
  type        = number
  default     = 1
}

variable "max_instance_count" {
  description = "Maximum number of EC2 instances"
  type        = number
  default     = 3
}

variable "ec2_role_name" {
  description = "Name of the IAM role to attach to EC2 instances"
  type        = string
}

variable "user_data_script" {
  description = "User data script for EC2 instance initialization"
  type        = string
}

variable "alb_security_group_ids" {
  description = "List of ALB security group IDs that can access EC2"
  type        = list(string)
  default     = []
}

variable "cloudfront_certificate_arn" {
  description = "SSL certificate ARN for HTTPS listener (from ACM or CloudFront)"
  type        = string
  default     = ""
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into EC2 instances"
  type        = string
  default     = "0.0.0.0/0"
}
