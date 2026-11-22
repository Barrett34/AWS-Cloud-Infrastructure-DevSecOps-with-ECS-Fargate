# Creates an ecs cluster to manage our frontend and backend containers

resource "aws_ecs_cluster" "main" {
  name = "techchallenge1-cluster"
}

# Define how ECS Fargate should run the React frontend container.

resource "aws_ecs_task_definition" "frontend" {

  #name used to group revisions of this task defintion
  family = "techchallenge1-frontend"

  # Fargate requires awsvpc networking
  network_mode = "awsvpc"

  # Tell ECS this task is designed to run on Fargate
  requires_compatibilities = ["FARGATE"]

  # Challenge requirement:
  # 512 CPU Units
  cpu = "512"

  #Challenge requirement:
  # 1024 MiB = 1 GB of memory
  memory = "1024"

  # Allow ECS Fargate to pull the private image from ECR
  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn

  # Describe the actual Docker contiainer an ECS should run.
  container_definitions = jsonencode([
    {
      name      = "frontend"
      image     = "${aws_ecr_repository.frontend.repository_url}:bootstrap"
      essential = true


      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.frontend.name
          "awslogs-region"        = "us-east-2"
          "awslogs-stream-prefix" = "frontend"
        }
      }


      portMappings = [
        {
          containerPort = 8080
          hostPort      = 8080
          protocol      = "tcp"
        }
      ]
    }
  ])
}

# Define how ECS Fargate should run the Express backend container.
resource "aws_ecs_task_definition" "backend" {

  # Name used to group revisions of this task definition.
  family = "techchallenge1-backend"

  # Fargate requires awsvpc networking.
  network_mode = "awsvpc"

  # Tell ECS this task is designed to run on Fargate.
  requires_compatibilities = ["FARGATE"]

  # Challenge requirement:
  # 512 CPU units = 0.5 vCPU.
  cpu = "512"

  # Challenge requirement:
  # 1024 MiB = 1 GB of memory.
  memory = "1024"

  # Allow ECS/Fargate to pull the private image from ECR.
  execution_role_arn = aws_iam_role.ecs_task_execution_role.arn

  # Describe the backend Docker container ECS should run.
  container_definitions = jsonencode([
    {
      name = "backend"

      # Use the backend Docker image stored in ECR.
      image = "${aws_ecr_repository.backend.repository_url}:bootstrap"

      # This container must stay running for the task to be considered healthy.
      essential = true



      # Prevent modifications to the container's root filesystem
      readonlyRootFilesystem = true

      linuxParameters = {
        capabilities = {
          drop = ["ALL"]
        }
      }

      # Non-sensitive PostgreSQL connection settings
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
          value = "postgres"
        }
      ]

      # Securely inject the PostgreSQL password from AWS Secrets Manager
      secrets = [
        {
          name      = "DB_PASSWORD"
          valueFrom = "${aws_db_instance.main.master_user_secret[0].secret_arn}:password::"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.backend.name
          "awslogs-region"        = "us-east-2"
          "awslogs-stream-prefix" = "backend"
        }
      }


      # The Express backend listens on port 8080.
      portMappings = [
        {
          containerPort = 8080
          protocol      = "tcp"
        }
      ]
    }
  ])
}

# Frontend ECS Service
# ------------------------

# Keep the frontend application running on ECS Fargate.

resource "aws_ecs_service" "frontend" {
  name            = "techchallenge1-frontend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.frontend.arn

  # Start with one frontend task running
  desired_count = 0

  # Run the container using serverless Fargate compute 
  launch_type = "FARGATE"

  lifecycle {
    ignore_changes = [
      desired_count,
      task_definition
    ]
  }

  # Connect the frontend ECS service to the frontend ALB target group.
  load_balancer {
    target_group_arn = aws_lb_target_group.frontend.arn
    container_name   = "frontend"
    container_port   = 8080
  }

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

#  BACKEND ECS SERVICE
# --------------------------------------------------

# Keep the backend application running on ECS Fargate.
resource "aws_ecs_service" "backend" {
  name            = "techchallenge1-backend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.backend.arn

  # Start with one backend task running.
  desired_count = 0

  # Run the container using serverless Fargate compute.
  launch_type = "FARGATE"

  lifecycle {
    ignore_changes = [
      desired_count,
      task_definition
    ]
  }

  # Connect the backend ECS service to the backend ALB target group.
  load_balancer {
    target_group_arn = aws_lb_target_group.backend.arn
    container_name   = "backend"
    container_port   = 8080
  }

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