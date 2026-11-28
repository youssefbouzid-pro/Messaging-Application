variable "project_name" {
  description = "Project name used for resource naming and the secret path."
  type        = string
  default     = "messaging"
}

variable "environment" {
  description = "Environment label, e.g. lab or production."
  type        = string
  default     = "lab"
}

variable "aws_region" {
  description = "AWS region for all resources."
  type        = string
  default     = "us-east-1"
}

variable "deployment_mode" {
  description = "lab uses public subnets for EC2 with no NAT; ha requires NAT and private app subnets."
  type        = string
  default     = "lab"

  validation {
    condition     = contains(["lab", "ha"], var.deployment_mode)
    error_message = "deployment_mode must be either lab or ha."
  }
}

variable "az_names" {
  description = "Two Availability Zones. Null discovers the first two available zones automatically."
  type        = list(string)
  default     = null
}

variable "vpc_cidr" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs for the ALB (and EC2 in lab mode)."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "app_subnet_cidrs" {
  description = "Private application subnet CIDRs used in ha mode."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "db_subnet_cidrs" {
  description = "Isolated database subnet CIDRs."
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "nat_gateway_enabled" {
  description = "Create a NAT Gateway. Disabled by default for AWS Academy Learner Lab."
  type        = bool
  default     = false
}

variable "ami_id" {
  description = "AMI ID. Null discovers the latest Amazon Linux 2023 x86_64 AMI."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "EC2 instance type for application servers."
  type        = string
  default     = "t3.micro"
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

variable "instance_profile_name" {
  description = "Existing IAM instance profile name. Reuses the Learner Lab LabInstanceProfile by default."
  type        = string
  default     = "LabInstanceProfile"
}

variable "key_pair_name" {
  description = "Optional existing EC2 key pair. SSH ingress remains disabled unless ssh_enabled is true."
  type        = string
  default     = null
}

variable "ssh_enabled" {
  description = "Enable SSH ingress from ssh_allowed_cidr."
  type        = bool
  default     = false
}

variable "ssh_allowed_cidr" {
  description = "Single trusted CIDR for SSH. Never use 0.0.0.0/0."
  type        = string
  default     = null
}

variable "asg_min_size" {
  description = "Minimum number of application instances."
  type        = number
  default     = 2
}

variable "asg_desired_capacity" {
  description = "Desired number of application instances."
  type        = number
  default     = 2
}

variable "asg_max_size" {
  description = "Maximum number of application instances."
  type        = number
  default     = 4
}

variable "cpu_target_value" {
  description = "Target average CPU utilization for ASG target tracking."
  type        = number
  default     = 60

  validation {
    condition     = var.cpu_target_value > 0 && var.cpu_target_value <= 100
    error_message = "cpu_target_value must be between 1 and 100."
  }
}

variable "app_port" {
  description = "Port the messaging application listens on."
  type        = number
  default     = 8080

  validation {
    condition     = var.app_port > 0 && var.app_port < 65536
    error_message = "app_port must be a valid TCP port."
  }
}

variable "app_health_path" {
  description = "HTTP path exposed by the application for health checks."
  type        = string
  default     = "/health"
}

variable "app_runtime" {
  description = "Runtime label used in documentation and bootstrap behaviour."
  type        = string
  default     = "python"
}

variable "install_python_deps" {
  description = "Create a Python virtual environment and install app_python_packages plus requirements.txt."
  type        = bool
  default     = true
}

variable "app_python_packages" {
  description = "Extra pip packages installed during bootstrap."
  type        = list(string)
  default     = []
}

variable "app_install_commands" {
  description = "Additional shell commands run before the service is started."
  type        = list(string)
  default     = []
}

variable "app_start_command" {
  description = "Systemd ExecStart command. Null uses the included reference application."
  type        = string
  default     = null
}

variable "app_log_level" {
  description = "Application log level."
  type        = string
  default     = "INFO"
}

variable "app_log_dir" {
  description = "Directory for application and bootstrap logs."
  type        = string
  default     = "/var/log/messaging"
}

variable "alb_idle_timeout" {
  description = "ALB idle timeout in seconds for long-lived WebSocket connections."
  type        = number
  default     = 120

  validation {
    condition     = var.alb_idle_timeout >= 60 && var.alb_idle_timeout <= 4000
    error_message = "alb_idle_timeout must be between 60 and 4000 seconds."
  }
}

variable "alb_deregistration_delay" {
  description = "Seconds ALB waits before deregistering targets."
  type        = number
  default     = 30
}

variable "alb_certificate_arn" {
  description = "ACM certificate ARN for the HTTPS listener. Null means HTTP only."
  type        = string
  default     = null
}

variable "redirect_http_to_https" {
  description = "Redirect HTTP to HTTPS when a certificate is configured."
  type        = bool
  default     = true
}

variable "db_engine" {
  description = "Database engine: postgres or mysql."
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.db_engine)
    error_message = "db_engine must be postgres or mysql."
  }
}

variable "db_engine_version" {
  description = "Database engine version."
  type        = string
  default     = "15"
}

variable "db_instance_class" {
  description = "RDS instance class. Use db.t3.micro for the Learner Lab."
  type        = string
  default     = "db.t3.micro"
}

variable "db_name" {
  description = "Initial database name."
  type        = string
  default     = "messaging"
}

variable "db_username" {
  description = "Database master username."
  type        = string
  default     = "messaging"
}

variable "db_password" {
  description = "Database master password. Stored in SSM Parameter Store as a SecureString."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8
    error_message = "db_password must be at least 8 characters long."
  }
}

variable "db_credentials_source" {
  description = "ssm fetches the password at boot using the instance profile; preprovisioned reads it from a file on EFS."
  type        = string
  default     = "ssm"

  validation {
    condition     = contains(["ssm", "preprovisioned"], var.db_credentials_source)
    error_message = "db_credentials_source must be ssm or preprovisioned."
  }
}

variable "db_multi_az" {
  description = "Enable RDS Multi-AZ synchronous standby. Disabled by default for the Learner Lab."
  type        = bool
  default     = false
}

variable "db_allocated_storage" {
  description = "Initial RDS storage in GiB."
  type        = number
  default     = 20
}

variable "db_max_allocated_storage" {
  description = "RDS storage autoscaling limit in GiB."
  type        = number
  default     = 100
}

variable "db_storage_type" {
  description = "RDS storage type."
  type        = string
  default     = "gp2"
}

variable "db_backup_retention_period" {
  description = "Automated backup retention in days."
  type        = number
  default     = 7
}

variable "db_deletion_protection" {
  description = "Enable RDS deletion protection."
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "Skip the final snapshot when the database is destroyed."
  type        = bool
  default     = true
}

variable "efs_mount_point" {
  description = "Local path where EFS is mounted on every instance."
  type        = string
  default     = "/mnt/efs"
}

variable "efs_performance_mode" {
  description = "EFS performance mode."
  type        = string
  default     = "generalPurpose"
}

variable "efs_throughput_mode" {
  description = "EFS throughput mode. Bursting is the lab-friendly default."
  type        = string
  default     = "bursting"
}

variable "efs_transition_to_ia" {
  description = "EFS lifecycle policy, e.g. AFTER_30_DAYS. Null disables it."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}
