output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR block."
  value       = module.vpc.vpc_cidr
}

output "availability_zones" {
  description = "Availability Zones used by the deployment."
  value       = local.az_names
}

output "public_subnet_ids" {
  description = "Public subnet IDs hosting the ALB."
  value       = module.vpc.public_subnet_ids
}

output "app_subnet_ids" {
  description = "Subnets hosting application instances."
  value       = local.app_subnet_ids
}

output "db_subnet_ids" {
  description = "Isolated database subnet IDs."
  value       = module.vpc.db_subnet_ids
}

output "nat_gateway_id" {
  description = "NAT Gateway ID when enabled."
  value       = module.vpc.nat_gateway_id
}

output "alb_dns_name" {
  description = "ALB DNS name; use this to reach the messaging application."
  value       = module.alb.alb_dns_name
}

output "alb_url" {
  description = "Base URL of the messaging application."
  value       = local.https_enabled ? "https://${module.alb.alb_dns_name}" : "http://${module.alb.alb_dns_name}"
}

output "alb_target_group_arn" {
  description = "Target group registered with the Auto Scaling Group."
  value       = module.alb.target_group_arn
}

output "https_enabled" {
  description = "Whether the HTTPS listener is configured."
  value       = local.https_enabled
}

output "asg_name" {
  description = "Auto Scaling Group name."
  value       = module.ec2_asg.asg_name
}

output "ami_id" {
  description = "AMI ID used by the launch template."
  value       = local.ami_id
}

output "rds_endpoint" {
  description = "RDS endpoint used as the application database host."
  value       = module.rds.db_endpoint
}

output "rds_address" {
  description = "RDS hostname."
  value       = module.rds.db_address
}

output "rds_port" {
  description = "RDS port."
  value       = module.rds.db_port
}

output "rds_multi_az" {
  description = "Whether the database is deployed as Multi-AZ."
  value       = var.db_multi_az
}

output "efs_id" {
  description = "EFS filesystem ID."
  value       = module.efs.efs_id
}

output "efs_dns_name" {
  description = "EFS DNS name used by the mount helper."
  value       = module.efs.efs_dns_name
}

output "efs_mount_point" {
  description = "Path where EFS is mounted on each application instance."
  value       = var.efs_mount_point
}

output "db_password_parameter" {
  description = "SSM SecureString parameter holding the database password, if used."
  value       = var.db_credentials_source == "ssm" ? local.secret_name : null
}

output "deployment_mode" {
  description = "Active deployment mode."
  value       = var.deployment_mode
}
