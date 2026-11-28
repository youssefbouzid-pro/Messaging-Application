output "alb_security_group_id" {
  description = "ALB security group ID."
  value       = aws_security_group.alb.id
}

output "ec2_security_group_id" {
  description = "Application security group ID."
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "RDS security group ID."
  value       = aws_security_group.rds.id
}

output "efs_security_group_id" {
  description = "EFS security group ID."
  value       = aws_security_group.efs.id
}
