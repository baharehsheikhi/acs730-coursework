module "infrastructure" {
  source = "../modules/infrastructure"

  environment        = var.environment
  instance_type      = var.instance_type
  instance_count     = var.instance_count
  ssm_parameter_name = var.ssm_parameter_name
}
