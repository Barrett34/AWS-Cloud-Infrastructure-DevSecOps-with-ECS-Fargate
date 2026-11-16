# Creates the ECR repository that will store Docker
# images for the React frontend

resource "aws_ecr_repository" "frontend" {

  name = "techchallenge1-frontend"

  force_delete = true

  #allows image tags to be reused during future deployments
  image_tag_mutability = "MUTABLE"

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

  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

}