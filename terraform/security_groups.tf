# Security group for frontend ECS tasks.

resource "aws_security_group" "frontend" {
  name        = "techchallenge1-frontend-sg"
  description = "Allow traffic to the frontend"
  vpc_id      = aws_vpc.main.id


  # Allow only the Application Load Balancer
  # to reach the frontend container on port 3000.
  
  ingress {
    description     = "Allow ALB to reach frontend"
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Allow the frontend to make outbound connections:

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    name = "techchallenge1-frontend-sg"
  }
}

# Security group for the backend ECS tasks.

resource "aws_security_group" "backend" {
  name        = "techchallenge1-backend-sg"
  description = "Allow traffic to the backend"
  vpc_id      = aws_vpc.main.id

  # Allow only the Application Load Balancer
  # to reach the backend container on port 8080.

  ingress {
    description     = "Allow ALB to reach backend"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Allow the backend to make outbound connections.

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "techchallenge1-backend-sg"
  }
}