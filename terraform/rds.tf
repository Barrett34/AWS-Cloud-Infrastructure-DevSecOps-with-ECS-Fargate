# Database subnet group for Amazon RDS
# Uses private subnets in two Availability Zones.

resource "aws_db_subnet_group" "main" {
  name = "techchallenge1-db-subnet-group"

  subnet_ids = [
    aws_subnet.private_1.id,
    aws_subnet.private_2.id
  ]

  tags = {
    Name = "techchallenge1-db-subnet-group"
  }
}

# Security group for the PostgreSQL RDS database.
resource "aws_security_group" "rds" {
  name        = "techchallenge1-rds-sg"
  description = "Allow PostgreSQL access from backend ECS only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL from backend ECS"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  tags = {
    Name = "techchallenge1-rds-sg"
  }
}

# Customer-managed KMS key for RDS encryption.
resource "aws_kms_key" "rds" {
  description             = "KMS key for Tech Challenge 1 V2 RDS encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Name = "techchallenge1-rds-kms"
  }
}

# Friendly alias for the KMS key.
resource "aws_kms_alias" "rds" {
  name          = "alias/techchallenge1-rds"
  target_key_id = aws_kms_key.rds.key_id
}

# PostgreSQL database running in private subnets
resource "aws_db_instance" "main" {
  identifier = "techchallenge1-postgres"

  engine         = "postgres"
  instance_class = "db.t3.micro"

  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp3"

  # Database configuration
  db_name  = "techchallenge1"
  username = "postgres"

  # AWS Secrets Manager manages the master password
  manage_master_user_password = true

  # Private networking
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  # Customer-managed KMS encryption
  storage_encrypted = true
  kms_key_id        = aws_kms_key.rds.arn

  # Development environment settings
  multi_az                = false
  backup_retention_period = 7
  deletion_protection     = false
  skip_final_snapshot     = true

  tags = {
    Name = "techchallenge1-postgres"
  }
}