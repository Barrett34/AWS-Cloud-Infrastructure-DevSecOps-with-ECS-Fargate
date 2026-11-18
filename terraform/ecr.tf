# Creates the ECR repository that will store Docker
# images for the React frontend

resource "aws_ecr_repository" "frontend" {

  name = "techchallenge1-frontend"

  # Prevent existing Docker image tags from being overwritten
  image_tag_mutability = "IMMUTABLE"

  # scan images when they are pushed to ECR
  image_scanning_configuration {
    scan_on_push = true
  }

}

resource "aws_ecr_repository" "backend" {

  name = "techchallenge1-backend"

  # Prevent existing Docker image tags from being overwritten
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

}