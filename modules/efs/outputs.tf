output "efs_id" {
  description = "EFS filesystem ID."
  value       = aws_efs_file_system.main.id
}

output "efs_arn" {
  description = "EFS filesystem ARN."
  value       = aws_efs_file_system.main.arn
}

output "efs_dns_name" {
  description = "DNS name used by the EFS mount helper."
  value       = aws_efs_file_system.main.dns_name
}

output "mount_target_ids" {
  description = "IDs of the EFS mount targets."
  value       = [for mount in aws_efs_mount_target.main : mount.id]
}

output "mount_target_subnet_ids" {
  description = "Subnets hosting the mount targets."
  value       = [for mount in aws_efs_mount_target.main : mount.subnet_id]
}
