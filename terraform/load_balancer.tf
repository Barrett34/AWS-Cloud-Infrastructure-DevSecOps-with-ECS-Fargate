# APPLICATION LOAD BALANCER SECURITY GROUP
# --------------------------------------------------

# Allow users on the internet to reach the load balancer over HTTP.

resource "aws_security_group" "alb" {
  name        = "techchallenge1-alb-sg"
  description = "Allow HTTP traffic to the application load balancer"
  vpc_id      = aws_vpc.main.id

  # incoming traffic
  ingress {
    description = "Allow HTTP from the internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# APPLICATION LOAD BALANCER
# --------------------------------------------------

# Create a public Application Load Balancer across both public subnets.

resource "aws_lb" "main" {
  name               = "techchallenge1-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb.id
  ]

  subnets = [
    aws_subnet.public_1.id,
    aws_subnet.public_2.id
  ]

  # Store ALB access logs in our private S3 bucket.
  access_logs {
    bucket  = aws_s3_bucket.alb_logs.id
    enabled = true
  }

  # Ensure S3 logging permissions exist before configuring the ALB.
  depends_on = [
    aws_s3_bucket_policy.alb_logs
  ]
}

# FRONTEND TARGET GROUP
# --------------------------------------------------

# Target group for the React frontend.
# Fargate requires target_type = "ip".
resource "aws_lb_target_group" "frontend" {
  name        = "techchallenge1-frontend-tg"
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# BACKEND TARGET GROUP
# --------------------------------------------------

# Target group for the Express backend.
resource "aws_lb_target_group" "backend" {
  name        = "techchallenge1-backend-tg"
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# HTTP LISTENER
# --------------------------------------------------
# SECURITY EXCEPTION:
# HTTP is temporarily enabled for development and testing.
# HTTPS requires a validated ACM certificate and a domain
# or subdomain that we can control.
#
# Before production deployment:
# 1. Configure an ACM certificate.
# 2. Add an HTTPS listener on port 443.
# 3. Redirect HTTP traffic to HTTPS.
# 4. Enforce TLS 1.2 or higher.
# Listen for HTTP traffic on port 80.
# By default, send traffic to the frontend.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP" # nosemgrep: terraform.aws.security.insecure-load-balancer-tls-version.insecure-load-balancer-tls-version

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }
}

# BACKEND PATH ROUTING
# --------------------------------------------------

# Requests beginning with /api are forwarded to the backend.

resource "aws_lb_listener_rule" "backend" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend.arn
  }

  condition {
    path_pattern {
      values = ["/api", "/api/*"]
    }
  }
}