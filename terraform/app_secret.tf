
# ============================================================
# TECH CHALLENGE 1 V2
# APPLICATION DATABASE CREDENTIALS
# ============================================================

# Create a dedicated Secrets Manager secret for the
# PostgreSQL application's database password.
#
# IMPORTANT:
# Terraform creates only the secret container.
# The password is populated securely after provisioning.
#
# No passwords are stored in Terraform configuration
# or Terraform state by this resource.

resource "aws_secretsmanager_secret" "app_db_password" {

  name = "techchallenge1/app/database-password"

  description = "PostgreSQL password for the restricted techchallenge1_app database user"

  # Allow recovery if the secret is accidentally deleted.
  recovery_window_in_days = 7

  tags = {
    Name        = "techchallenge1-app-database-password"
    Project     = "tech-challenge-1-v2"
    Environment = "development"
    ManagedBy   = "Terraform"
  }
}

# ============================================================
# OUTPUT SECRET ARN
# ============================================================

# This ARN will be referenced by the ECS task definition.
# The ARN identifies the secret but does not contain its value.

output "app_db_password_secret_arn" {
  description = "ARN of the application's PostgreSQL password secret"
  value       = aws_secretsmanager_secret.app_db_password.arn
}
