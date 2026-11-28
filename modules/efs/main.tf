resource "aws_efs_file_system" "main" {
  creation_token   = "${var.name_prefix}-efs"
  encrypted        = var.encrypted
  performance_mode = var.performance_mode
  throughput_mode  = var.throughput_mode

  dynamic "lifecycle_policy" {
    for_each = var.transition_to_ia != null ? [1] : []

    content {
      transition_to_ia = var.transition_to_ia
    }
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-efs" })
}

resource "aws_efs_mount_target" "main" {
  for_each = { for index, subnet_id in var.subnet_ids : index => subnet_id }

  file_system_id  = aws_efs_file_system.main.id
  subnet_id       = each.value
  security_groups = [var.security_group_id]
}
