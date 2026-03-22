# RDS Module Variables

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where RDS will be deployed"
  type        = string
}

variable "database_subnet_ids" {
  description = "List of database subnet IDs for Multi-AZ deployment"
  type        = list(string)
}

variable "ec2_security_group_ids" {
  description = "Security groups allowed to access RDS"
  type        = list(string)
}

variable "db_identifier" {
  description = "RDS instance identifier"
  type        = string
}

variable "db_engine" {
  description = "Database engine (mysql, postgresql)"
  type        = string
  default     = "mysql"
}

variable "db_engine_version" {
  description = "Database engine version"
  type        = string
  default     = "8.0"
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

variable "max_allocated_storage" {
  description = "Maximum storage that can be provisioned (auto-scaling)"
  type        = number
  default     = 100
}

variable "db_username" {
  description = "Master username for RDS"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Master password for RDS (use Secrets Manager in production)"
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Initial database name"
  type        = string
  default     = "cloudcampus_db"
}

variable "parameter_family" {
  description = "DB parameter group family"
  type        = string
  default     = "mysql8.0"
}

variable "kms_key_id" {
  description = "KMS key ID for encryption (use aws:kms for default)"
  type        = string
  default     = "aws/rds"
}

variable "backup_retention_period" {
  description = "Backup retention period in days"
  type        = number
  default     = 7
}
