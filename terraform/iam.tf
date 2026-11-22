
# ============================================================
# TECH CHALLENGE 1 V2
# ECS TASK EXECUTION IAM ROLE
# ============================================================

# Allow ECS Fargate to assume this role when starting tasks.

resource "aws_iam_role" "ecs_task_execution_role" {
  name = "techchallenge1-ecs-task-execution-role"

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

# ============================================================
# ECS TASK EXECUTION POLICY
# ============================================================

# AWS-managed permissions required to:
# - Pull private container images from Amazon ECR
# - Send application logs to Amazon CloudWatch

resource "aws_iam_role_policy_attachment" "ecs_task_exection_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# ============================================================
# APPLICATION DATABASE SECRET ACCESS
# ============================================================

# Grant the ECS execution role permission to retrieve
# the dedicated application's PostgreSQL password.
#
# This replaces the previous permission to retrieve
# the RDS master database password.
#
# The application does not need administrator credentials.

resource "aws_iam_role_policy" "ecs_rds_secret" {
  name = "techchallenge1-ecs-rds-secret"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadApplicationDatabasePassword"
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue"
        ]

        Resource = [
          aws_secretsmanager_secret.app_db_password.arn
        ]
      }
    ]
  })
}
