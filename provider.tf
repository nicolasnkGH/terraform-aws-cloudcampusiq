# =============================================================================
# CloudCampusIQ - Terraform Provider Configuration
# =============================================================================

provider "aws" {
  region = var.aws_region

  # Default tags for all resources
  default_tags {
    tags = {
      Project     = "CloudCampusIQ"
      Environment = var.environment
      ManagedBy   = "Terraform"
      CreatedDate = timestamp()
      Owner       = "Nicolas Teixeira"
    }
  }

  # Skip metadata API check for local development
  skip_metadata_api_check = false

  # Skip resource access validation
  skip_requesting_account_id = false

  # Configure retries for AWS API calls
  max_retries = 5
}
