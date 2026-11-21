
# CloudWatch log group for the frontend ECS service
resource "aws_cloudwatch_log_group" "frontend" {
  name              = "/ecs/techchallenge1-frontend"
  retention_in_days = 7

  tags = {
    Project     = "tech-challenge-1-v2"
    Environment = "production"
  }
}

# CloudWatch log group for the backend ECS service
resource "aws_cloudwatch_log_group" "backend" {
  name              = "/ecs/techchallenge1-backend"
  retention_in_days = 7

  tags = {
    Project     = "tech-challenge-1-v2"
    Environment = "production"
  }
}
