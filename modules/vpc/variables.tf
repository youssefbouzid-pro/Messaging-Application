variable "az_names" {
  description = "Exactly two Availability Zones in the target region."
  type        = list(string)

  validation {
    condition     = length(var.az_names) == 2
    error_message = "Provide exactly two availability zone names."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDRs for the two public subnets (ALB, and app instances in lab mode)."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "app_subnet_cidrs" {
  description = "CIDRs for the two private application subnets (used when NAT is enabled)."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "db_subnet_cidrs" {
  description = "CIDRs for the two isolated database subnets."
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "nat_gateway_enabled" {
  description = "Create a NAT Gateway for private application subnets. Disabled by default for Learner Lab."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
