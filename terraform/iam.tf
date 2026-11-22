# Creates an IAM role that ECS Fargate can assume
# when it starts our frontend and backend tasks.

resource "aws_iam_role" "ecs_task_execution_role" {
  name = "techchallenge1-ecs-task-execution-role"

  # Trust policy: allows the ECS tasks service to assume this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}

# Attach AWS's managed ECS task execution policy.
# This gives Fargate permission to pull images from ECR
# and send logs to CloudWatch when logging is configured.

resource "aws_iam_role_policy_attachment" "ecs_task_exection_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Allow ECS to retrieve the RDS-managed database credentials.
resource "aws_iam_role_policy" "ecs_rds_secret" {
  name = "techchallenge1-ecs-rds-secret"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue"
        ]

        Resource = [
          aws_db_instance.main.master_user_secret[0].secret_arn
        ]
      }
    ]
  })
}