# IAM role assumed by EventBridge Scheduler.
resource "aws_iam_role" "scheduler_role" {
  name = "techchallenge1-scheduler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "scheduler.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# Allow Scheduler to invoke only our health-check Lambda.
resource "aws_iam_role_policy" "scheduler_invoke_lambda" {
  name = "techchallenge1-scheduler-invoke-lambda"
  role = aws_iam_role.scheduler_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "lambda:InvokeFunction"
      Resource = aws_lambda_function.health_check.arn
    }]
  })
}

# Invoke the Lambda health check every five minutes.
resource "aws_scheduler_schedule" "health_check" {
  name       = "techchallenge1-health-check-schedule"
  group_name = "default"

  schedule_expression          = "rate(5 minutes)"
  schedule_expression_timezone = "UTC"

  # Keep the schedule disabled until the backend URL is ready.
  state = "DISABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = aws_lambda_function.health_check.arn
    role_arn = aws_iam_role.scheduler_role.arn

    retry_policy {
      maximum_retry_attempts = 0
    }
  }
}