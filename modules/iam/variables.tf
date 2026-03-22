# IAM Module Variables

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "s3_bucket_name" {
  description = "Name for the S3 bucket"
  type        = string
}
