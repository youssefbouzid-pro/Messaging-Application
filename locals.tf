locals {
  tags = merge({
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }, var.tags)

  az_names = var.az_names != null ? var.az_names : slice(data.aws_availability_zones.available[0].names, 0, 2)
  ami_id   = var.ami_id != null ? var.ami_id : data.aws_ami.al2023[0].id

  db_port        = var.db_engine == "postgres" ? 5432 : 3306
  https_enabled  = var.alb_certificate_arn != null
  app_subnet_ids = var.nat_gateway_enabled ? module.vpc.app_subnet_ids : module.vpc.public_subnet_ids
  secret_name    = "/${var.project_name}/${var.environment}/db/password"
  start_command  = var.app_start_command != null ? var.app_start_command : "/opt/messaging/venv/bin/python /opt/messaging/app/app.py"
  pip_packages   = join(" ", concat(["aiohttp"], var.app_python_packages))

  user_data = templatefile("${path.module}/templates/user_data.tftpl", {
    region                 = var.aws_region
    project_name           = var.project_name
    environment            = var.environment
    app_port               = var.app_port
    app_health_path        = var.app_health_path
    app_runtime            = var.app_runtime
    install_python_deps    = var.install_python_deps
    pip_packages           = local.pip_packages
    app_install_commands   = var.app_install_commands
    app_start_command      = local.start_command
    app_py_b64             = base64encode(file("${path.module}/app/app.py"))
    requirements_b64       = base64encode(file("${path.module}/app/requirements.txt"))
    efs_dns_name           = module.efs.efs_dns_name
    efs_mount_point        = var.efs_mount_point
    db_host                = module.rds.db_address
    db_port                = module.rds.db_port
    db_name                = var.db_name
    db_username            = var.db_username
    db_engine              = var.db_engine
    db_credentials_source  = var.db_credentials_source
    db_password_param_name = local.secret_name
    log_dir                = var.app_log_dir
    log_level              = var.app_log_level
  })
}
