output "instance_ids" {
  value = module.infrastructure.instance_ids
}

output "public_ips" {
  value = module.infrastructure.public_ips
}

output "security_group_id" {
  value = module.infrastructure.security_group_id
}

output "cpu_alarm_name" {
  value = module.infrastructure.cpu_alarm_name
}

output "app_secret" {
  value     = module.infrastructure.app_secret
  sensitive = true
}
