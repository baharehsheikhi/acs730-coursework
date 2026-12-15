variable "monitored_instance_id" {
  description = "EC2 instance hosting the application"
  type        = string
}

resource "aws_sns_topic" "alerts" {
  kms_master_key_id = aws_kms_key.sns.arn
  name              = "${var.project}-alerts"
}

resource "aws_cloudwatch_metric_alarm" "instance_health" {
  alarm_name          = "${var.project}-instance-health"
  alarm_description   = "Detect EC2 instance status check failures"
  namespace           = "AWS/EC2"
  metric_name         = "StatusCheckFailed"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "breaching"

  dimensions = {
    InstanceId = var.monitored_instance_id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

resource "aws_kms_key" "sns" {
  description             = "Customer-managed encryption key for SNS"
  enable_key_rotation     = true
  deletion_window_in_days = 7
}
