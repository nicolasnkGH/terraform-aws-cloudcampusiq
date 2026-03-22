# IAM Module Outputs

output "ec2_role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2_role.arn
}

output "ec2_role_name" {
  description = "Name of the EC2 IAM role"
  value       = aws_iam_role.ec2_role.name
}

output "s3_bucket_arn" {
  description = "ARN of the course materials S3 bucket"
  value       = aws_s3_bucket.course_materials.arn
}

output "s3_bucket_name" {
  description = "Name of the course materials S3 bucket"
  value       = aws_s3_bucket.course_materials.bucket
}
