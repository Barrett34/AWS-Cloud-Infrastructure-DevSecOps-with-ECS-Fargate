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
      image     = "${aws_ecr_repository.frontend.repository_url}:latest"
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
      image = "${aws_ecr_repository.backend.repository_url}:latest"

      # This container must stay running for the task to be considered healthy.
      essential = true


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
  desired_count = 1

  # Run the container using serverless Fargate compute 
  launch_type = "FARGATE"

  # Connect the frontend ECS service to the frontend ALB target group.
  load_balancer {
    target_group_arn = aws_lb_target_group.frontend.arn
    container_name   = "frontend"
    container_port   = 8080
  }

  network_configuration {
    # ECS can place the task in either public subnet.
    subnets = [
      aws_subnet.public_1.id,
      aws_subnet.public_2.id
    ]

    # Apply our frontend firewall rules.
    security_groups = [
      aws_security_group.frontend.id
    ]

    # Give the Fargate task a public IP address
    assign_public_ip = true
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
  desired_count = 1

  # Run the container using serverless Fargate compute.
  launch_type = "FARGATE"

  # Connect the backend ECS service to the backend ALB target group.
  load_balancer {
    target_group_arn = aws_lb_target_group.backend.arn
    container_name   = "backend"
    container_port   = 8080
  }

  network_configuration {
    # ECS can place the task in either public subnet.
    subnets = [
      aws_subnet.public_1.id,
      aws_subnet.public_2.id
    ]

    # Apply our backend firewall rules.
    security_groups = [
      aws_security_group.backend.id
    ]

    # Give the Fargate task a public IP address.
    assign_public_ip = true
  }
}