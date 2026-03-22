# EC2 Module Outputs

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.alb.dns_name
}

output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.ec2.name
}

output "launch_template_id" {
  description = "ID of the launch template"
  value       = aws_launch_template.ec2.id
}

output "target_group_arn" {
  description = "ARN of the target group"
  value       = aws_lb_target_group.ec2.arn
}

output "ec2_security_group_id" {
  description = "ID of the EC2 security group"
  value       = aws_security_group.ec2.id
}
