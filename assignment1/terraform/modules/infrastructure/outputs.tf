output "instance_ids" {
  description = "EC2 instance IDs"
  value       = aws_instance.web[*].id
}

output "public_ips" {
  description = "EC2 public IP addresses"
  value       = aws_instance.web[*].public_ip
}

output "security_group_id" {
  description = "Web security group ID"
  value       = aws_security_group.web.id
}

output "cpu_alarm_name" {
  description = "CloudWatch CPU alarm name"
  value       = aws_cloudwatch_metric_alarm.cpu.alarm_name
}

output "app_secret" {
  description = "Application secret retrieved from SSM"
  value       = data.aws_ssm_parameter.app_secret.value
  sensitive   = true
}
