
# Tech Challenge 1 V2 — AWS Cloud & DevSecOps Infrastructure

## Project Overview

Tech Challenge 1 V2 is an AWS Cloud and DevSecOps engineering project focused on designing, securing, automating, and managing containerized application infrastructure.

The application consists of:

- React frontend
- Node.js / Express backend
- PostgreSQL database

The infrastructure is defined using Terraform, with Amazon ECS and AWS Fargate providing container orchestration and compute.

Two CI/CD pipelines are supported:

1. Jenkins
2. GitHub Actions

The project incorporates infrastructure as code, container security, identity management, automated deployment, monitoring, and deployment reliability.

**Current status:** Infrastructure configuration has been validated through Terraform. The V2 infrastructure has not been applied to AWS.

---

## Architecture

### Jenkins CI/CD Architecture

![Jenkins Architecture](images/jenkins-diagram.png)

### GitHub Actions Deployment Architecture

![GitHub Actions Architecture](images/gitops-diagram.png)

### Infrastructure Overview

```text
                 Internet
                    |
                    v
         Application Load Balancer
                    |
          +---------+---------+
          |                   |
          v                   v
    Frontend Target     Backend Target
        Group               Group
          |                   |
          v                   v
     ECS Fargate         ECS Fargate
      Frontend             Backend
          |                   |
          |                   v
          |             PostgreSQL RDS
          |             Private Subnets
          |                   |
          |             KMS Encryption
          |                   
          +-------------------+
                    |
              CloudWatch
```

The frontend and backend ECS workloads are configured to run in private subnets.

The Application Load Balancer provides the public entry point and routes traffic to the appropriate ECS target groups.

---

## Technology Stack

| Category | Technologies |
|----------|--------------|
| Cloud Platform | AWS |
| Infrastructure as Code | Terraform |
| Containers | Docker |
| Container Orchestration | Amazon ECS |
| Serverless Compute | AWS Fargate |
| Container Registry | Amazon ECR |
| CI/CD | Jenkins, GitHub Actions |
| Authentication | AWS IAM, GitHub OIDC |
| Networking | VPC, Subnets, NAT Gateway, Internet Gateway |
| Load Balancing | Application Load Balancer |
| Database | Amazon RDS PostgreSQL |
| Secrets Management | AWS Secrets Manager |
| Encryption | AWS KMS |
| Static Analysis | Semgrep |
| Container Security | Trivy |
| Infrastructure Security | Trivy IaC Scanning |
| Logging | Amazon CloudWatch |
| Metrics | Prometheus |
| Visualization | Grafana |
| Serverless Monitoring | AWS Lambda |
| Scheduling | Amazon EventBridge Scheduler |
| DNS / TLS | Amazon Route 53, AWS Certificate Manager |
| Frontend | React |
| Backend | Node.js, Express |

---

## AWS Networking Architecture

Terraform defines a VPC using the following CIDR block:

`10.0.0.0/16`

The infrastructure includes two public and two private subnets distributed across two Availability Zones.

| Subnet | CIDR | Availability Zone |
|--------|------|-------------------|
| Public Subnet 1 | 10.0.1.0/24 | us-east-2a |
| Public Subnet 2 | 10.0.2.0/24 | us-east-2b |
| Private Subnet 1 | 10.0.3.0/24 | us-east-2a |
| Private Subnet 2 | 10.0.4.0/24 | us-east-2b |

### Public Subnets

The public subnets provide connectivity for:

- Application Load Balancer
- NAT Gateway

The Internet Gateway provides internet connectivity for public resources.

### Private Subnets

The private subnets host:

- ECS frontend tasks
- ECS backend tasks
- PostgreSQL RDS database

The ECS tasks are configured without public IP addresses.

A NAT Gateway provides outbound internet access for private workloads.

### Security Groups

Security groups restrict access between application components.

- Public HTTP traffic reaches the ALB on port 80.
- ECS application traffic is routed through the ALB.
- PostgreSQL accepts port 5432 connections from the backend ECS security group.
- The RDS instance is not publicly accessible.

---

## Amazon ECS and AWS Fargate

The application uses Amazon ECS with the Fargate launch type.

Two ECS services are defined:

- `techchallenge1-frontend-service`
- `techchallenge1-backend-service`

Each task definition specifies:

- 512 CPU units
- 1024 MiB memory
- Private networking
- CloudWatch logging
- Container images stored in Amazon ECR

### ECS Deployment Reliability

Both ECS services are configured with deployment circuit breakers.

This configuration allows ECS to detect failed rolling deployments and automatically roll back when a previous completed deployment is available.

### ECS Auto Scaling

Terraform configures ECS Service Auto Scaling using average CPU utilization.

Configured target utilization:

`50%`

The current autoscaling configuration defines a range of 1–4 tasks per service.

The infrastructure must be reviewed for consistency with the initial ECS `desired_count = 0` bootstrap configuration before deployment.

---

## Amazon ECR

Two private Amazon ECR repositories are used:

```text
techchallenge1-frontend
techchallenge1-backend
```

The CI/CD pipelines build and tag Docker images before publishing approved versions to ECR.

Unique image tags are used to identify deployment revisions.

ECR image immutability protects existing tagged images from being overwritten.

---

## PostgreSQL Database Security

Amazon RDS PostgreSQL provides the application's relational database.

Configuration includes:

- PostgreSQL database engine
- Private subnet placement
- No public database access
- Customer-managed KMS encryption
- AWS-managed master password
- Seven-day backup retention
- TLS-encrypted database connections

### Least-Privilege Database Access

The application is designed to use a dedicated PostgreSQL account:

`techchallenge1_app`

This account is separate from the RDS master account.

The application's database permissions are defined in:

```text
database/setup_app_user.sql
```

The application account is granted the database and schema permissions required for its workload without PostgreSQL administrator privileges.

### Secrets Manager Integration

The application's database password is stored separately in AWS Secrets Manager.

Terraform defines the application secret in:

```text
terraform/app_secret.tf
```

The ECS task execution role is granted access to retrieve the application secret.

The backend receives database credentials through ECS secret injection rather than hard-coded application credentials.

**Deployment prerequisite:** The PostgreSQL application role and corresponding secret value must be initialized before starting the backend ECS service.

---

## Application Load Balancer

The Application Load Balancer provides the public application entry point.

It uses separate target groups for frontend and backend services.

Routing configuration:

| Request Path | Destination |
|--------------|-------------|
| `/` | Frontend ECS service |
| `/api` | Backend ECS service |
| `/api/*` | Backend ECS service |

The ALB also performs HTTP health checks.

Access logs are configured for storage in Amazon S3.

### HTTPS Configuration

Route 53 and AWS Certificate Manager support an optional custom domain and TLS certificate.

Custom domain support is disabled by default.

The default development configuration uses HTTP on port 80.

A production deployment should enable HTTPS and redirect HTTP requests to HTTPS.

---

## Jenkins CI/CD Pipeline

The Jenkins pipeline is defined in:

```text
Jenkinsfile
```

The pipeline includes:

1. GitHub source checkout
2. Required tool verification
3. Semgrep source-code security scanning
4. Trivy Terraform security scanning
5. Backend Docker image build
6. Frontend Docker image build
7. Trivy container image scanning
8. Docker image tagging
9. Manual deployment approval
10. Amazon ECR authentication
11. Image publication to ECR
12. ECS backend deployment
13. ECS frontend deployment
14. ECS service stability verification

### Deployment Approval

A manual Jenkins approval stage prevents AWS deployment from proceeding automatically.

The pipeline must receive approval before pushing images and updating ECS services.

---

## GitHub Actions CI/CD Pipeline

The GitHub Actions workflow is located at:

```text
.github/workflows/deploy-ecs.yml
```

The workflow is manually triggered using `workflow_dispatch`.

The `deploy` input defaults to `false`.

### Security Job

The security job performs:

- Semgrep static application security scanning
- Trivy filesystem vulnerability scanning
- Trivy Terraform misconfiguration scanning

### Image Security Job

The image security job:

- Builds both Docker images
- Scans both images using Trivy
- Exports the scanned images
- Generates a SHA-256 checksum
- Uploads the images as workflow artifacts

### Deployment Job

The deployment job runs only when explicitly authorized.

It:

1. Downloads the scanned images.
2. Verifies image archive integrity.
3. Loads the approved images.
4. Authenticates to AWS using OIDC.
5. Publishes images to Amazon ECR.
6. Registers new ECS task definition revisions.
7. Updates the ECS services.
8. Waits for ECS deployment stability.

The production environment provides additional deployment restrictions.

---

## AWS Authentication with GitHub OIDC

GitHub Actions uses OpenID Connect to authenticate with AWS.

This allows the deployment workflow to obtain temporary AWS credentials instead of storing long-lived AWS access keys as repository secrets.

The IAM trust configuration is restricted to the authorized GitHub repository and production environment.

AWS permissions are scoped to the resources required for deployment.

---

## DevSecOps Security Controls

Security is incorporated into infrastructure and deployment configuration.

| Security Control | Implementation |
|------------------|----------------|
| Source-code scanning | Semgrep |
| Image vulnerability scanning | Trivy |
| Terraform scanning | Trivy |
| Image tag immutability | Amazon ECR |
| Temporary CI credentials | GitHub OIDC |
| Application secrets | AWS Secrets Manager |
| Database encryption | AWS KMS |
| Database access restrictions | Security groups |
| Database authorization | Dedicated PostgreSQL role |
| ECS container hardening | Read-only root filesystem, dropped capabilities |
| Controlled deployment | Manual approval |
| Failed deployment recovery | ECS deployment circuit breaker |

Terraform misconfiguration scanning initially operates in report-only mode so findings can be reviewed before introducing additional deployment-blocking policies.

---

## Observability and Monitoring

### Amazon CloudWatch

CloudWatch log groups collect application logs from both ECS services.

The configured log retention period is seven days.

### Prometheus

The Express backend exposes application metrics at:

```text
/metrics
```

Metrics include:

- HTTP request counts
- HTTP request durations
- Application response status codes
- Default Node.js process metrics

Prometheus can scrape this endpoint for metrics collection.

### Grafana

Grafana is used with the local Prometheus monitoring setup to visualize application metrics.

The local monitoring configuration is separate from the AWS infrastructure.

### AWS Lambda

Terraform configures a Python Lambda function to check the backend endpoint through the ALB.

### EventBridge Scheduler

EventBridge Scheduler is configured to invoke the Lambda function every five minutes.

The schedule is disabled by default and must be explicitly enabled when the application is deployed and ready.

---

## Infrastructure as Code

Terraform configuration is located in:

```text
terraform/
```

Terraform manages resources such as:

- VPC and networking
- Internet Gateway and NAT Gateway
- Security groups
- Application Load Balancer
- ECS services and task definitions
- ECS Auto Scaling
- ECR repositories
- IAM roles and policies
- PostgreSQL RDS
- KMS encryption
- Secrets Manager
- CloudWatch
- Lambda
- EventBridge Scheduler
- Optional Route 53 and ACM configuration

### Terraform Validation

The infrastructure was checked using:

```bash
terraform fmt
terraform validate
terraform plan
```

Latest reported plan summary:

```text
Plan: 54 to add, 1 to change, 0 to destroy.
```

This plan includes the dedicated application password secret.

Terraform validation confirms configuration syntax and provider-level validation, while `terraform plan` previews infrastructure changes.

These commands do not demonstrate successful live deployment.

---

## Deployment Preparation

The infrastructure is currently maintained in validation-only mode.

Before deploying to AWS, the following prerequisites must be addressed:

1. Review Terraform plan details and expected AWS costs.
2. Resolve the ECS autoscaling minimum-capacity and bootstrap-count interaction.
3. Provision approved infrastructure.
4. Initialize the dedicated PostgreSQL application role.
5. Populate its matching Secrets Manager password.
6. Confirm ECS task startup permissions and database connectivity.
7. Publish container images through an approved CI/CD deployment.
8. Verify ALB routing and ECS health checks.
9. Verify CloudWatch logging and application metrics.
10. Enable optional monitoring schedules and HTTPS only when ready.

No AWS deployment should be initiated without explicit approval.

---

## Project Status

| Component | Status |
|-----------|--------|
| Docker application configuration | Prepared |
| Terraform infrastructure | Validated and planned |
| ECS / Fargate resources | Defined in Terraform |
| Jenkins pipeline | Configured |
| GitHub Actions pipeline | Configured |
| Semgrep scanning | Integrated |
| Trivy container scanning | Integrated |
| Terraform security scanning | Configured |
| ECS deployment rollback | Configured |
| RDS least-privilege role | SQL prepared |
| Application Secrets Manager secret | Terraform configured |
| CloudWatch | Configured |
| Prometheus / Grafana | Local monitoring setup |
| Lambda health check | Terraform configured |
| EventBridge schedule | Configured, disabled |
| Route 53 / ACM | Optional, disabled |
| V2 AWS deployment | Not yet performed |

---

## Engineering Experience Demonstrated

This project demonstrates hands-on experience with:

- Designing AWS networking and application infrastructure
- Building reusable infrastructure with Terraform
- Containerizing frontend and backend applications
- Configuring ECS Fargate task definitions and services
- Managing container images in Amazon ECR
- Implementing Jenkins and GitHub Actions CI/CD
- Securing CI/CD authentication with GitHub OIDC
- Integrating SAST and container security scanning
- Implementing Terraform misconfiguration scanning
- Designing private PostgreSQL database access
- Using Secrets Manager and KMS for credential and data protection
- Configuring ECS service scaling and rollback
- Integrating application logging and monitoring

The goal is to demonstrate practical AWS Cloud, infrastructure automation, deployment engineering, and DevSecOps knowledge.

---

## Repository

GitHub:
https://github.com/Barrett34/devops-tech-challenge1

## Current Project Milestone

Tech Challenge 1 V2 has reached the infrastructure configuration and security-hardening milestone.

The next major milestone is controlled AWS provisioning and end-to-end deployment verification, subject to explicit approval.
