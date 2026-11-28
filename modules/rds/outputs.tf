output "db_instance_id" {
  description = "RDS instance identifier."
  value       = aws_db_instance.main.id
}

output "db_arn" {
  description = "RDS instance ARN."
  value       = aws_db_instance.main.arn
}

output "db_address" {
  description = "Database hostname."
  value       = aws_db_instance.main.address
}

output "db_endpoint" {
  description = "Full database endpoint (host:port)."
  value       = aws_db_instance.main.endpoint
}

output "db_port" {
  description = "Database port."
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "Initial database name."
  value       = aws_db_instance.main.db_name
}

output "db_subnet_group_name" {
  description = "Database subnet group name."
  value       = aws_db_subnet_group.main.name
}
