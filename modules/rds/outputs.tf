# RDS Module Outputs

output "rds_endpoint" {
  description = "RDS instance endpoint address"
  value       = aws_db_instance.main.endpoint
}

output "rds_port" {
  description = "RDS instance port"
  value       = aws_db_instance.main.port
}

output "rds_arn" {
  description = "ARN of the RDS instance"
  value       = aws_db_instance.main.arn
}

output "rds_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.main.id
}

output "db_security_group_id" {
  description = "ID of the RDS security group"
  value       = aws_security_group.rds.id
}
