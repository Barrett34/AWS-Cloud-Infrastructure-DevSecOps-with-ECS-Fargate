
# ============================================================
# TECH CHALLENGE 1 V2
# AMAZON ECS FARGATE INFRASTRUCTURE
# ============================================================

# ============================================================
# ECS CLUSTER
# ============================================================

resource "aws_ecs_cluster" "main" {
  name = "techchallenge1-cluster"
}

# ============================================================
# FRONTEND TASK DEFINITION
# ============================================================

resource "aws_ecs_task_definition" "frontend" {
  family                   = "techchallenge1-frontend"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]

  cpu    = "512"
  memory = "1024"

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn

  container_definitions = jsonencode([
    {
      name      = "frontend"
      image     = "${aws_ecr_repository.frontend.repository_url}:bootstrap"
      essential = true

      portMappings = [
        {
          containerPort = 8080
          hostPort      = 8080
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.frontend.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "frontend"
        }
      }
    }
  ])
}

# ============================================================
# BACKEND TASK DEFINITION
# ============================================================

resource "aws_ecs_task_definition" "backend" {
  family                   = "techchallenge1-backend"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]

  cpu    = "512"
  memory = "1024"

  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn

  container_definitions = jsonencode([
    {
      name      = "backend"
      image     = "${aws_ecr_repository.backend.repository_url}:bootstrap"
      essential = true

      # ======================================================
      # CONTAINER HARDENING
      # ======================================================

      readonlyRootFilesystem = true

      linuxParameters = {
        capabilities = {
          drop = ["ALL"]
        }
      }

      # ======================================================
      # POSTGRESQL CONNECTION SETTINGS
      # ======================================================

      # Non-sensitive database connection information.
      # The application no longer uses the postgres
      # master account.

      environment = [
        {
          name  = "DB_HOST"
          value = aws_db_instance.main.address
        },
        {
          name  = "DB_PORT"
          value = "5432"
        },
        {
          name  = "DB_NAME"
          value = "techchallenge1"
        },
        {
          name  = "DB_USER"
          value = "techchallenge1_app"
        }
      ]

      # ======================================================
      # AWS SECRETS MANAGER
      # ======================================================

      # ECS retrieves the application password at task startup.
      # The password is never included directly in Terraform.

      secrets = [
        {
          name      = "DB_PASSWORD"
          valueFrom = aws_secretsmanager_secret.app_db_password.arn
        }
      ]

      # ======================================================
      # BACKEND CONTAINER PORT
      # ======================================================

      portMappings = [
        {
          containerPort = 8080
          protocol      = "tcp"
        }
      ]

      # ======================================================
      # CLOUDWATCH LOGGING
      # ======================================================

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.backend.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "backend"
        }
      }
    }
  ])
}

# ============================================================
# FRONTEND ECS SERVICE
# ============================================================

resource "aws_ecs_service" "frontend" {
  name            = "techchallenge1-frontend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.frontend.arn

  launch_type   = "FARGATE"
  desired_count = 0

  # ==========================================================
  # AUTOMATIC DEPLOYMENT ROLLBACK
  # ==========================================================

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Jenkins and GitHub Actions manage deployment revisions
  # and the running task count.

  lifecycle {
    ignore_changes = [
      desired_count,
      task_definition
    ]
  }

  # ==========================================================
  # APPLICATION LOAD BALANCER
  # ==========================================================

  load_balancer {
    target_group_arn = aws_lb_target_group.frontend.arn
    container_name   = "frontend"
    container_port   = 8080
  }

  # ==========================================================
  # PRIVATE NETWORKING
  # ==========================================================

  network_configuration {
    subnets = [
      aws_subnet.private_1.id,
      aws_subnet.private_2.id
    ]

    security_groups = [
      aws_security_group.frontend.id
    ]

    assign_public_ip = false
  }
}

# ============================================================
# BACKEND ECS SERVICE
# ============================================================

resource "aws_ecs_service" "backend" {
  name            = "techchallenge1-backend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.backend.arn

  launch_type   = "FARGATE"
  desired_count = 0

  # ==========================================================
  # AUTOMATIC DEPLOYMENT ROLLBACK
  # ==========================================================

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Jenkins and GitHub Actions manage deployments.

  lifecycle {
    ignore_changes = [
      desired_count,
      task_definition
    ]
  }

  # ==========================================================
  # APPLICATION LOAD BALANCER
  # ==========================================================

  load_balancer {
    target_group_arn = aws_lb_target_group.backend.arn
    container_name   = "backend"
    container_port   = 8080
  }

  # ==========================================================
  # PRIVATE NETWORKING
  # ==========================================================

  network_configuration {
    subnets = [
      aws_subnet.private_1.id,
      aws_subnet.private_2.id
    ]

    security_groups = [
      aws_security_group.backend.id
    ]

    assign_public_ip = false
  }
}
