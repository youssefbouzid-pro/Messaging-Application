data "aws_availability_zones" "available" {
  count = var.az_names == null ? 1 : 0
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

data "aws_ami" "al2023" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

check "ssh_never_open_to_world" {
  assert {
    condition     = !var.ssh_enabled || var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "SSH must never be exposed to 0.0.0.0/0. Set ssh_allowed_cidr to a single trusted CIDR."
  }

  assert {
    condition     = !var.ssh_enabled || var.ssh_allowed_cidr != null
    error_message = "ssh_enabled = true requires ssh_allowed_cidr."
  }
}

check "ha_mode_requires_nat" {
  assert {
    condition     = var.deployment_mode != "ha" || var.nat_gateway_enabled
    error_message = "deployment_mode = ha requires nat_gateway_enabled = true so private app subnets can reach the internet."
  }
}

check "asg_capacity_is_valid" {
  assert {
    condition     = var.asg_min_size >= 2 && var.asg_desired_capacity >= var.asg_min_size && var.asg_max_size >= var.asg_desired_capacity
    error_message = "ASG sizes must satisfy 2 <= min <= desired <= max."
  }
}

resource "aws_ssm_parameter" "db_password" {
  count       = var.db_credentials_source == "ssm" ? 1 : 0
  name        = local.secret_name
  description = "Database master password for ${var.project_name}-${var.environment}"
  type        = "SecureString"
  value       = var.db_password

  tags = local.tags
}

module "vpc" {
  source = "./modules/vpc"

  az_names            = local.az_names
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs
  app_subnet_cidrs    = var.app_subnet_cidrs
  db_subnet_cidrs     = var.db_subnet_cidrs
  nat_gateway_enabled = var.nat_gateway_enabled
  tags                = local.tags
}

module "security_groups" {
  source = "./modules/security-groups"

  vpc_id           = module.vpc.vpc_id
  name_prefix      = "${var.project_name}-${var.environment}"
  app_port         = var.app_port
  db_port          = local.db_port
  https_enabled    = local.https_enabled
  ssh_enabled      = var.ssh_enabled
  ssh_allowed_cidr = var.ssh_allowed_cidr
  tags             = local.tags
}

module "alb" {
  source = "./modules/alb"

  name_prefix            = "${var.project_name}-${var.environment}"
  vpc_id                 = module.vpc.vpc_id
  subnet_ids             = module.vpc.public_subnet_ids
  security_group_id      = module.security_groups.alb_security_group_id
  app_port               = var.app_port
  health_check_path      = var.app_health_path
  deregistration_delay   = var.alb_deregistration_delay
  idle_timeout           = var.alb_idle_timeout
  certificate_arn        = var.alb_certificate_arn
  redirect_http_to_https = var.redirect_http_to_https
  tags                   = local.tags
}

module "rds" {
  source = "./modules/rds"

  identifier              = "${var.project_name}-${var.environment}-db"
  engine                  = var.db_engine
  engine_version          = var.db_engine_version
  instance_class          = var.db_instance_class
  db_name                 = var.db_name
  username                = var.db_username
  password                = var.db_password
  subnet_ids              = module.vpc.db_subnet_ids
  security_group_id       = module.security_groups.rds_security_group_id
  multi_az                = var.db_multi_az
  allocated_storage       = var.db_allocated_storage
  max_allocated_storage   = var.db_max_allocated_storage
  storage_type            = var.db_storage_type
  backup_retention_period = var.db_backup_retention_period
  deletion_protection     = var.db_deletion_protection
  skip_final_snapshot     = var.db_skip_final_snapshot
  tags                    = local.tags
}

module "efs" {
  source = "./modules/efs"

  name_prefix       = "${var.project_name}-${var.environment}"
  vpc_id            = module.vpc.vpc_id
  subnet_ids        = module.vpc.app_subnet_ids
  security_group_id = module.security_groups.efs_security_group_id
  encrypted         = true
  performance_mode  = var.efs_performance_mode
  throughput_mode   = var.efs_throughput_mode
  transition_to_ia  = var.efs_transition_to_ia
  tags              = local.tags
}

module "ec2_asg" {
  source = "./modules/ec2-asg"

  name_prefix               = "${var.project_name}-${var.environment}"
  ami_id                    = local.ami_id
  instance_type             = var.instance_type
  subnet_ids                = local.app_subnet_ids
  security_group_ids        = [module.security_groups.ec2_security_group_id]
  instance_profile_name     = var.instance_profile_name
  key_name                  = var.key_pair_name
  user_data                 = local.user_data
  min_size                  = var.asg_min_size
  desired_capacity          = var.asg_desired_capacity
  max_size                  = var.asg_max_size
  target_group_arn          = module.alb.target_group_arn
  health_check_grace_period = 300
  cpu_target_value          = var.cpu_target_value
  root_volume_size          = var.root_volume_size
  root_volume_type          = var.root_volume_type
  tags                      = local.tags
}
