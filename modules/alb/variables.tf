variable "name_prefix" {
  description = "Prefix for ALB resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the target group."
  type        = string
}

variable "subnet_ids" {
  description = "Two public subnet IDs for the ALB."
  type        = list(string)
}

variable "security_group_id" {
  description = "ALB security group ID."
  type        = string
}

variable "app_port" {
  description = "Port the application listens on."
  type        = number
  default     = 8080
}

variable "health_check_path" {
  description = "Path used for target health checks."
  type        = string
  default     = "/health"
}

variable "deregistration_delay" {
  description = "Seconds to wait before deregistering a target."
  type        = number
  default     = 30
}

variable "idle_timeout" {
  description = "ALB idle timeout in seconds; must exceed WebSocket expectations."
  type        = number
  default     = 60
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS. Null means HTTP only."
  type        = string
  default     = null
}

variable "redirect_http_to_https" {
  description = "Redirect port 80 to 443 when a certificate is configured."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
