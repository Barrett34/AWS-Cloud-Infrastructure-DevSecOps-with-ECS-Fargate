# Creates the ECR repository that will store Docker
# images for the React frontend

resource "aws_ecr_repository" "frontend" {

  name = "techchallenge1-frontend"

  force_delete = true

  # Prevent existing Docker image tags from being overwritten
  image_tag_mutability = "IMMUTABLE"


  # scan images when they are pushed to ECR
  image_scanning_configuration {
    scan_on_push = true
  }

}

# Creates the ECR repository that will store Docker 
# images for the Node.js Express backend

resource "aws_ecr_repository" "backend" {

  name = "techchallenge1-backend"

  force_delete = true

  # Prevent existing Docker image tags from being overwritten
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

}