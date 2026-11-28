output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.main.cidr_block
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway."
  value       = aws_internet_gateway.main.id
}

output "public_subnet_ids" {
  description = "IDs of the two public subnets."
  value       = aws_subnet.public[*].id
}

output "app_subnet_ids" {
  description = "IDs of the two private application subnets."
  value       = aws_subnet.app[*].id
}

output "db_subnet_ids" {
  description = "IDs of the two isolated database subnets."
  value       = aws_subnet.db[*].id
}

output "public_route_table_id" {
  description = "Public route table ID."
  value       = aws_route_table.public.id
}

output "app_route_table_ids" {
  description = "Private application route table IDs."
  value       = aws_route_table.app[*].id
}

output "db_route_table_id" {
  description = "Isolated database route table ID."
  value       = aws_route_table.db.id
}

output "nat_gateway_id" {
  description = "NAT Gateway ID when enabled, otherwise null."
  value       = var.nat_gateway_enabled ? aws_nat_gateway.main[0].id : null
}

output "az_names" {
  description = "Availability Zones used by the subnets."
  value       = var.az_names
}
