# Package the Python Lambda function into a ZIP file.
data "archive_file" "health_check" {
  type        = "zip"
  source_file = "${path.module}/../lambda/health_check/lambda_function.py"
  output_path = "${path.module}/health_check.zip"
}

# IAM role assumed by the Lambda function.
resource "aws_iam_role" "lambda_health_check" {
  name = "techchallenge1-health-check-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# Allow Lambda to write logs to CloudWatch.
resource "aws_iam_role_policy_attachment" "lambda_logging" {
  role       = aws_iam_role.lambda_health_check.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Define the Lambda function.
resource "aws_lambda_function" "health_check" {
  function_name = "techchallenge1-backend-health-check"

  filename         = data.archive_file.health_check.output_path
  source_code_hash = data.archive_file.health_check.output_base64sha256

  role    = aws_iam_role.lambda_health_check.arn
  handler = "lambda_function.lambda_handler"
  runtime = "python3.12"

  timeout     = 10
  memory_size = 128

  environment {
    variables = {
      # Placeholder until we configure the AWS backend endpoint.
      BACKEND_URL = "http://${aws_lb.main.dns_name}/api"
    }
  }

  tags = {
    Project = "Tech-Challenge-1-V2"
  }
}