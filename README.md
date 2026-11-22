
# Tech Challenge 1 V2 — AWS Cloud Infrastructure & DevSecOps

> **AWS · Terraform · ECS Fargate · Docker · Jenkins · GitHub Actions · PostgreSQL · DevSecOps**

## Project Overview

Tech Challenge 1 V2 is a cloud infrastructure and DevSecOps engineering project built around a containerized **React frontend** and **Node.js/Express backend**, supported by an Amazon RDS PostgreSQL database.

The project demonstrates AWS infrastructure design, container orchestration, CI/CD automation, secure cloud authentication, database security, application monitoring, and deployment reliability.

Infrastructure is managed using Terraform, while two independent deployment pipelines—**Jenkins and GitHub Actions**—support the application delivery lifecycle.

### Key Engineering Achievements

- Designed a multi-Availability Zone AWS VPC with public and private subnets, NAT Gateway, Internet Gateway, route tables, and security groups.
- Configured frontend and backend applications using Amazon ECS and AWS Fargate.
- Developed Jenkins and GitHub Actions pipelines for Docker image creation, security scanning, ECR publishing, and AWS ECS deployment.
- Implemented GitHub OIDC authentication for temporary AWS credentials.
- Integrated Semgrep and Trivy for source-code, infrastructure, and container security scanning.
- Designed secure PostgreSQL connectivity using Amazon RDS, AWS KMS, Secrets Manager, and a dedicated least-privilege database user.
- Configured ECS automatic deployment rollback and CPU-based service autoscaling.
- Integrated CloudWatch logging, Prometheus metrics, Grafana dashboards, and Lambda-based health monitoring.

---

## Architecture Diagrams

### Jenkins CI/CD and AWS Infrastructure

![Jenkins CI/CD Architecture](images/jenkins-eraser.png)

### GitHub Actions DevSecOps Architecture

![GitHub Actions DevSecOps Architecture](images/github-actions-eraser.png)

The diagrams illustrate the deployment and infrastructure architecture. Terraform configuration is the authoritative reference for specific infrastructure settings.

### Application Architecture

```mermaid
flowchart TB
    User[Users / Browser] --> ALB[Application Load Balancer]
    ALB -->|/| FE[React Frontend - ECS Fargate]
    ALB -->|/api| BE[Express Backend - ECS Fargate]
    BE -->|TLS / PostgreSQL| RDS[(Amazon RDS PostgreSQL)]
    Secrets[Secrets Manager] -.-> BE
    KMS[AWS KMS] -.-> RDS
    FE --> CW[CloudWatch Logs]
    BE --> CW
    BE --> Metrics[Prometheus Metrics]
```

The ALB provides the public application entry point. ECS services and RDS are configured within private subnets.

---

## Technology Stack

| Category | Technologies |
|---|---|
| Cloud Platform | Amazon Web Services |
| Infrastructure as Code | Terraform |
| Containerization | Docker |
| Container Orchestration | Amazon ECS |
| Compute | AWS Fargate |
| Container Registry | Amazon ECR |
| CI/CD | Jenkins, GitHub Actions |
| Authentication | AWS IAM, GitHub OIDC |
| Networking | VPC, Subnets, NAT Gateway, Internet Gateway |
| Load Balancing | Application Load Balancer |
| Database | Amazon RDS PostgreSQL |
| Secrets Management | AWS Secrets Manager |
| Encryption | AWS KMS |
| Security Scanning | Semgrep, Trivy |
| Monitoring | CloudWatch, Prometheus, Grafana |
| Health Monitoring | AWS Lambda, EventBridge Scheduler |
| Frontend | React |
| Backend | Node.js, Express |
| Optional DNS / TLS | Route 53, AWS Certificate Manager |

---

## AWS Networking Architecture

Terraform defines a VPC within the `us-east-2` AWS region.

**VPC CIDR:** `10.0.0.0/16`

### Subnet Configuration

| Subnet | CIDR | Availability Zone |
|---|---|---|
| Public Subnet 1 | 10.0.1.0/24 | us-east-2a |
| Public Subnet 2 | 10.0.2.0/24 | us-east-2b |
| Private Subnet 1 | 10.0.3.0/24 | us-east-2a |
| Private Subnet 2 | 10.0.4.0/24 | us-east-2b |

### Public Subnets

Public subnets support:

- Application Load Balancer
- NAT Gateway
- Internet Gateway routing

### Private Subnets

Private subnets support:

- ECS frontend services
- ECS backend services
- Amazon RDS PostgreSQL

ECS tasks are configured without public IP addresses.

A NAT Gateway provides outbound connectivity for resources in private subnets.

### Security Groups

Network access is restricted through security groups:

- HTTP traffic reaches the Application Load Balancer.
- ECS application services receive traffic through the ALB.
- PostgreSQL port 5432 is restricted to the backend ECS security group.
- RDS is configured without public access.

---

## Containerized Application Deployment

The project contains two independently containerized services.

### React Frontend

The React frontend is packaged into a Docker image and deployed through Amazon ECS Fargate.

### Node.js / Express Backend

The backend provides application API endpoints, database health checks, and Prometheus metrics.

The backend uses TLS-encrypted connections to PostgreSQL.

### Container Configuration

Each ECS task definition uses:

- 512 CPU units
- 1024 MiB memory
- AWS Fargate
- Private networking
- CloudWatch logging
- Port 8080

### Amazon ECR

Container images are published to separate ECR repositories:

```text
techchallenge1-frontend
techchallenge1-backend
```

Versioned image tags allow deployment pipelines to identify individual releases.

---

## Amazon ECS Deployment Reliability

### Rolling Deployments

Jenkins and GitHub Actions register updated ECS task definition revisions containing the approved Docker image tags.

ECS services are updated to use those task definitions.

### Automatic Deployment Rollback

Both ECS services have deployment circuit breakers configured with rollback enabled.

If an ECS rolling deployment fails, ECS can restore a previous successfully completed deployment when one exists.

### ECS Service Auto Scaling

Both frontend and backend services have CPU-based autoscaling policies.

Configuration:

| Setting | Value |
|---|---|
| Minimum capacity | 0 tasks |
| Maximum capacity | 4 tasks |
| Target CPU utilization | 50% |
| Scale-out cooldown | 60 seconds |
| Scale-in cooldown | 60 seconds |

The initial infrastructure configuration uses zero ECS tasks.

CI/CD deployment commands explicitly increase the desired task count to one. CPU-based scaling can then adjust capacity based on available utilization metrics.

---

## Jenkins CI/CD Pipeline

The Jenkins pipeline is defined in:

`Jenkinsfile`

### Deployment Workflow

```mermaid
flowchart TD
    A[GitHub Repository] --> B[Jenkins Checkout]
    B --> C[Semgrep Security Scan]
    C --> D[Terraform Security Scan]
    D --> E[Build Docker Images]
    E --> F[Trivy Image Scanning]
    F --> G{Manual Deployment Approval}
    G -->|Approved| H[Push Images to Amazon ECR]
    H --> I[Register ECS Task Definitions]
    I --> J[Update ECS Services]
    J --> K[Wait for ECS Stability]
```

### Pipeline Capabilities

The Jenkins pipeline:

1. Retrieves application source code.
2. Verifies required tools.
3. Performs Semgrep static analysis.
4. Scans Terraform configurations with Trivy.
5. Builds frontend and backend Docker images.
6. Scans images for HIGH and CRITICAL vulnerabilities.
7. Tags approved images.
8. Requires manual deployment approval.
9. Authenticates to Amazon ECR.
10. Publishes Docker images.
11. Registers updated ECS task definitions.
12. Updates both ECS services.
13. Waits for ECS service stability.

This provides a controlled release process with security scanning and manual authorization before AWS deployment.

---

## GitHub Actions CI/CD Pipeline

The GitHub Actions workflow is stored in:

`.github/workflows/deploy-ecs.yml`

The workflow is manually triggered using `workflow_dispatch`.

The deployment input defaults to `false`.

### Security Scanning Job

The security job performs:

- Semgrep SAST scanning
- Trivy filesystem vulnerability scanning
- Trivy Terraform misconfiguration scanning

Terraform misconfiguration findings are initially report-only.

### Docker Image Security Job

The image security job:

- Builds frontend and backend Docker images.
- Performs Trivy image vulnerability scanning.
- Exports the scanned images.
- Generates an SHA-256 checksum.
- Uploads the scanned images as workflow artifacts.

### AWS Deployment Job

The deployment job runs when explicitly authorized.

It:

1. Downloads scanned Docker images.
2. Verifies image archive integrity.
3. Loads the approved container images.
4. Authenticates with AWS using GitHub OIDC.
5. Tags and pushes images to Amazon ECR.
6. Registers updated ECS task definitions.
7. Updates frontend and backend ECS services.
8. Waits for deployment stability.

The workflow uses a protected GitHub production environment.

### GitHub Actions Deployment Flow

```mermaid
flowchart TD
    A[GitHub Actions] --> B[Security Scanning]
    B --> C[Build Docker Images]
    C --> D[Trivy Image Scanning]
    D --> E[Save Scanned Images]
    E --> F{Deployment Authorized?}
    F -->|Yes| G[OIDC Authentication]
    G --> H[Amazon ECR]
    H --> I[Amazon ECS]
    I --> J[AWS Fargate]
    J --> K[Application Load Balancer]
```

---

## AWS IAM and OIDC Security

GitHub Actions authenticates with AWS using OpenID Connect.

OIDC allows workflows to request temporary credentials rather than storing permanent AWS access keys.

The AWS IAM trust relationship is restricted to the authorized GitHub repository and production deployment environment.

IAM policies limit the permissions granted to deployment workflows and ECS tasks.

---

## PostgreSQL Database and Security

Amazon RDS PostgreSQL provides the backend's relational database infrastructure.

### Database Configuration

- PostgreSQL engine
- Private subnet deployment
- No public access
- 20 GB initial allocated storage
- Customer-managed AWS KMS encryption
- Seven-day backup retention
- TLS database connectivity

### Least-Privilege Application Account

The backend is configured to connect using:

`techchallenge1_app`

This dedicated database user is separate from the RDS master account.

Application permissions are defined in:

`database/setup_app_user.sql`

The role is designed without PostgreSQL administrator privileges.

### AWS Secrets Manager

The application's database password is managed through a dedicated AWS Secrets Manager secret.

Terraform defines the secret in:

`terraform/app_secret.tf`

The ECS task execution role is restricted to retrieving the application credential.

ECS injects the password into the backend container during task startup.

The PostgreSQL application role and matching password secret must be initialized as part of database provisioning.

---

## DevSecOps Security Controls

| Control | Implementation |
|---|---|
| Static Application Security | Semgrep |
| Container Vulnerability Scanning | Trivy |
| Infrastructure Security Scanning | Trivy Terraform scanning |
| AWS Authentication | GitHub OIDC |
| Secrets Management | AWS Secrets Manager |
| Database Encryption | AWS KMS |
| Network Isolation | Private subnets and security groups |
| Container Hardening | Read-only root filesystem and reduced capabilities |
| Deployment Authorization | Jenkins approval and GitHub production controls |
| Deployment Rollback | ECS circuit breaker |
| Image Integrity | Unique image tags and SHA-256 archive verification |

---

## Monitoring and Observability

### Amazon CloudWatch

Both ECS services use CloudWatch log groups.

The configured log retention period is seven days.

### Prometheus

The Express backend exposes application metrics at:

`/metrics`

Metrics include:

- HTTP request counts
- HTTP request durations
- Response status codes
- Node.js process metrics

### Grafana

Grafana dashboards visualize application metrics collected by the local Prometheus monitoring setup.

Monitoring configuration files are located in:

`monitoring/`

### AWS Lambda and EventBridge

Terraform defines a Python Lambda function for backend health monitoring.

EventBridge Scheduler is configured with a five-minute interval.

The schedule is disabled by default until the application endpoint is ready.

---

## Application Load Balancer

The ALB routes requests to separate frontend and backend target groups.

| Request Path | Destination |
|---|---|
| `/` | Frontend ECS service |
| `/api` | Backend ECS service |
| `/api/*` | Backend ECS service |

Health checks monitor the availability of ECS targets.

Application Load Balancer access logging is configured using Amazon S3.

### HTTPS and Custom Domain

Terraform includes optional Route 53 and AWS Certificate Manager resources.

Custom-domain support is disabled by default.

The initial ALB configuration uses HTTP on port 80. HTTPS and HTTP-to-HTTPS redirection should be enabled before exposing sensitive production traffic.

---

## Repository Structure

```text
.
├── .github/
│   └── workflows/
│       └── deploy-ecs.yml
├── backend/
│   ├── Dockerfile
│   ├── index.js
│   ├── db.js
│   └── certs/
├── frontend/
│   └── Dockerfile
├── database/
│   └── setup_app_user.sql
├── images/
│   ├── jenkins-eraser.png
│   └── github-actions-eraser.png
├── lambda/
│   └── health_check/
├── monitoring/
│   ├── prometheus.yml
│   └── grafana-dashboard.json
├── terraform/
│   ├── network.tf
│   ├── ecs.tf
│   ├── autoscaling.tf
│   ├── rds.tf
│   ├── app_secret.tf
│   ├── iam.tf
│   └── ...
├── Jenkinsfile
└── README.md
```

---

## Infrastructure Management

Terraform configuration is maintained in:

`terraform/`

### Infrastructure Review Commands

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Terraform manages the AWS infrastructure, including networking, ECS, ECR, RDS, IAM, encryption, logging, and monitoring resources.

Infrastructure provisioning is performed separately through an approved Terraform deployment.

### Deployment Verification

The end-to-end deployment workflow includes:

1. Provisioning AWS infrastructure.
2. Initializing the PostgreSQL application account and credentials.
3. Publishing approved Docker images to ECR.
4. Updating ECS Fargate services.
5. Verifying ALB target health and application endpoints.
6. Confirming database connectivity.
7. Reviewing CloudWatch logs and application metrics.
8. Checking deployment stability and rollback behavior.

The V2 Terraform infrastructure has been validated and planned. Live deployment verification is a separate operational milestone.

---

## Engineering Skills Demonstrated

This project demonstrates practical experience designing and configuring:

- AWS cloud infrastructure
- Infrastructure as Code with Terraform
- VPC networking and private subnet architecture
- Docker containerization
- Amazon ECS and AWS Fargate
- Amazon ECR image management
- Jenkins and GitHub Actions CI/CD
- GitHub OIDC and IAM security
- DevSecOps scanning using Semgrep and Trivy
- RDS PostgreSQL security and encryption
- Secrets Manager integration
- ECS autoscaling and deployment rollback
- CloudWatch, Prometheus, and Grafana observability

The project emphasizes secure infrastructure design, repeatable deployment workflows, container orchestration, and cloud engineering practices.

---

## Repository

https://github.com/Barrett34/devops-tech-challenge1
