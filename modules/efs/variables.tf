variable "name_prefix" {
  description = "Prefix for EFS resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID (informational; mount targets are bound to subnets)."
  type        = string
  default     = null
}

variable "subnet_ids" {
  description = "Subnet IDs for mount targets, one per Availability Zone."
  type        = list(string)
}

variable "security_group_id" {
  description = "EFS security group ID."
  type        = string
}

variable "encrypted" {
  description = "Encrypt the filesystem at rest with the AWS managed EFS key."
  type        = bool
  default     = true
}

variable "performance_mode" {
  description = "EFS performance mode."
  type        = string
  default     = "generalPurpose"
}

variable "throughput_mode" {
  description = "EFS throughput mode. Bursting is the lab-friendly default."
  type        = string
  default     = "bursting"
}

variable "transition_to_ia" {
  description = "Lifecycle policy to move inactive files to Infrequent Access, e.g. AFTER_30_DAYS. Null disables it."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
