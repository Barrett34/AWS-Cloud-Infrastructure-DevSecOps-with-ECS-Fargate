# Display the frontend ECR repository URL after Terraform runs

output "frontend_ecr_repository_url" {
  value = aws_ecr_repository.frontend.repository_url
}

# Display the backend ECR repository URL after Terraform runs

output "backend_ecr_repository_repository_url" {
  value = aws_ecr_repository.backend.repository_url
}