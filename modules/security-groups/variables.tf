variable "vpc_id" {
  description = "VPC ID for the security groups."
  type        = string
}

variable "name_prefix" {
  description = "Prefix for security group names."
  type        = string
}

variable "app_port" {
  description = "Port the application listens on behind the ALB."
  type        = number
  default     = 8080
}

variable "db_port" {
  description = "Database port (5432 for PostgreSQL, 3306 for MySQL)."
  type        = number
}

variable "https_enabled" {
  description = "Whether the ALB has an HTTPS listener."
  type        = bool
  default     = false
}

variable "ssh_enabled" {
  description = "Enable SSH ingress from a single trusted CIDR."
  type        = bool
  default     = false
}

variable "ssh_allowed_cidr" {
  description = "Trusted CIDR allowed to SSH into instances when SSH is enabled."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
