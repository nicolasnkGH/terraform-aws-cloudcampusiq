# =============================================================================
# CloudCampusIQ - AWS Infrastructure as Code
# WGU D782 Task 1 & 2 Implementation
# Author: Nicolas Teixeira
# Description: Multi-tier cloud architecture with VPC, EC2 Auto Scaling, RDS, S3, CloudFront, and WAF
# =============================================================================

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Optional: Remote state backend for team collaboration
  # backend "s3" {
  #   bucket         = "your-terraform-state-bucket"
  #   key            = "cloudcampusiq/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-state-lock"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "CloudCampusIQ"
      Environment = var.environment
      ManagedBy   = "Terraform"
      CreatedDate = "2026-03-22"
      Owner       = "Nicolas Teixeira"
    }
  }
}
