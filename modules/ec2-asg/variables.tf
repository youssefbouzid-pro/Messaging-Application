variable "name_prefix" {
  description = "Prefix for launch template and ASG names."
  type        = string
}

variable "ami_id" {
  description = "AMI ID used by the launch template."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}

variable "subnet_ids" {
  description = "Subnets where instances are launched (two AZs)."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security groups attached to instances."
  type        = list(string)
}

variable "instance_profile_name" {
  description = "Name of an existing IAM instance profile, e.g. LabInstanceProfile. Null omits it."
  type        = string
  default     = null
}

variable "key_name" {
  description = "Optional existing EC2 key pair name. SSH ingress is disabled by default."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Raw bootstrap script; the module base64-encodes it for the launch template."
  type        = string
}

variable "min_size" {
  description = "Minimum ASG size."
  type        = number
  default     = 2
}

variable "desired_capacity" {
  description = "Desired ASG capacity."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum ASG size."
  type        = number
  default     = 4
}

variable "target_group_arn" {
  description = "ALB target group ARN registered with the ASG."
  type        = string
}

variable "health_check_grace_period" {
  description = "Seconds before ELB health checks can replace an instance."
  type        = number
  default     = 300
}

variable "cpu_target_value" {
  description = "Target average CPU utilization for the scaling policy."
  type        = number
  default     = 60
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB."
  type        = number
  default     = 20
}

variable "root_volume_type" {
  description = "Root EBS volume type."
  type        = string
  default     = "gp3"
}

variable "tags" {
  description = "Tags applied to all resources and propagated to instances."
  type        = map(string)
  default     = {}
}
