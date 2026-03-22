# VPC Module Outputs

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = [aws_subnet.public_1.id, aws_subnet.public_2.id]
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = [aws_subnet.private_1.id, aws_subnet.private_2.id]
}

output "database_subnet_ids" {
  description = "List of database subnet IDs"
  value       = [aws_subnet.database_1.id, aws_subnet.database_2.id]
}

output "availability_zones" {
  description = "List of availability zones in the VPC"
  value       = [aws_subnet.public_1.availability_zone, aws_subnet.public_2.availability_zone]
}

output "public_route_table_ids" {
  description = "Public route table ID"
  value       = [aws_route_table.public.id]
}

output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = [aws_nat_gateway.main_1.id, aws_nat_gateway.main_2.id]
}
