output "asg_id" {
  description = "Auto Scaling Group ID."
  value       = aws_autoscaling_group.main.id
}

output "asg_name" {
  description = "Auto Scaling Group name."
  value       = aws_autoscaling_group.main.name
}

output "launch_template_id" {
  description = "Launch template ID."
  value       = aws_launch_template.main.id
}

output "launch_template_version" {
  description = "Default launch template version."
  value       = aws_launch_template.main.default_version
}

output "scaling_policy_arn" {
  description = "ARN of the CPU target tracking policy."
  value       = aws_autoscaling_policy.cpu_target_tracking.arn
}
