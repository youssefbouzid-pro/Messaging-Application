variable "identifier" {
  description = "RDS database instance identifier."
  type        = string
}

variable "engine" {
  description = "Database engine: postgres or mysql."
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Database engine version."
  type        = string
  default     = "15"
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t3.micro"
}

variable "db_name" {
  description = "Name of the initial database."
  type        = string
  default     = "messaging"
}

variable "username" {
  description = "Master database username."
  type        = string
}

variable "password" {
  description = "Master database password."
  type        = string
  sensitive   = true
}

variable "subnet_ids" {
  description = "Isolated database subnet IDs."
  type        = list(string)
}

variable "security_group_id" {
  description = "RDS security group ID."
  type        = string
}

variable "multi_az" {
  description = "Deploy a synchronous standby in a second Availability Zone."
  type        = bool
  default     = false
}

variable "allocated_storage" {
  description = "Initial allocated storage in GiB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Upper bound for storage autoscaling; 0 disables autoscaling."
  type        = number
  default     = 100
}

variable "storage_type" {
  description = "RDS storage type."
  type        = string
  default     = "gp2"
}

variable "backup_retention_period" {
  description = "Automated backup retention in days."
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Prevent accidental deletion of the database."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy. Lab-friendly default."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
