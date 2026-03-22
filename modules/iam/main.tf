# =============================================================================
# IAM Module - Identity and Access Management
# Implements Least Privilege for CloudCampusIQ components
# =============================================================================

# EC2 Role - Attached to EC2 instances in Auto Scaling Group
resource "aws_iam_role" "ec2_role" {
  name = "${var.environment}-cloudcampusiq-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.environment}-cloudcampusiq-ec2-role"
  }
}

# S3 ReadOnly Access Policy
resource "aws_iam_role_policy" "s3_read_access" {
  name = "${var.environment}-cloudcampusiq-s3-read-access"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.course_materials.arn,
          "${aws_s3_bucket.course_materials.arn}/*"
        ]
      }
    ]
  })
}

# SSM Managed Instance Core Policy - Allows management without SSH
resource "aws_iam_role_policy_attachment" "ssm_managed" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# CloudWatch Agent Policy - Metrics and logging
resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# S3 Upload Policy (for syllabus updates) - Customer Inline Policy
resource "aws_iam_role_policy" "s3_upload_access" {
  name = "${var.environment}-cloudcampusiq-s3-upload-access"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.course_materials.arn}/*"
      }
    ]
  })
}

# S3 Bucket for Course Materials - Private bucket with public access blocked
resource "aws_s3_bucket" "course_materials" {
  bucket = var.s3_bucket_name

  tags = {
    Name        = "${var.environment}-cloudcampusiq-course-materials"
    Environment = var.environment
  }
}

# Block all public access to the S3 bucket
resource "aws_s3_bucket_public_access_block" "course_materials" {
  bucket                  = aws_s3_bucket.course_materials.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 Lifecycle Policy - Cost optimization
resource "aws_s3_bucket_lifecycle_configuration" "course_materials" {
  bucket = aws_s3_bucket.course_materials.id

  rule {
    id     = "transition-to-ia-and-glacier"
    status = "Enabled"

    transition {
      days          = 90
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 365
      storage_class = "GLACIER"
    }

    expiration {
      days = 2555 # 7 years
    }
  }
}

# S3 Bucket Policy - Restrict access to authenticated users only
resource "aws_s3_bucket_policy" "course_materials" {
  bucket = aws_s3_bucket.course_materials.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudCampusIQAppAccess"
        Effect    = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${aws_iam_role.ec2_role.name}"
        }
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.course_materials.arn}/*"
      },
      {
        Sid       = "DenyAllPublicAccess"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = [
          aws_s3_bucket.course_materials.arn,
          "${aws_s3_bucket.course_materials.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = false
          }
        }
      }
    ]
  })
}
