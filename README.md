# DevOps Tech Challenge 1

## Project Overview

This project demonstrates how I containerized and deployed a frontend and backend application to AWS.

The frontend is built with React, and the backend is built with Node.js and Express.

I used Docker to containerize both applications, Terraform to create the AWS infrastructure, Amazon ECR to store the Docker images, and Amazon ECS with Fargate to run the containers.

I also implemented two CI/CD deployment methods:

- Jenkins
- GitHub Actions / GitOps

Both pipelines can build the Docker images, push them to Amazon ECR, and deploy the application to Amazon ECS.

---

## Architecture

```text
Developer
    |
    | git push
    v
GitHub Repository
    |
    +-----------------------+
    |                       |
    v                       v
Jenkins                GitHub Actions
Pipeline               GitOps Pipeline
    |                       |
    |                  AWS OIDC / IAM
    |                       |
    +-----------+-----------+
                |
                v
        Build Docker Images
                |
                v
           Amazon ECR
                |
                v
          Amazon ECS
           (Fargate)
          /         \
     Frontend      Backend
          \         /
           \       /
       Application
      Load Balancer
                |
                v
              User
```

---

## Technologies Used

- AWS
- Amazon ECS
- AWS Fargate
- Amazon ECR
- Application Load Balancer
- IAM
- EC2
- Docker
- Terraform
- Jenkins
- GitHub Actions
- GitHub OIDC
- Git
- React
- Node.js
- Express

---

## Application Structure

The project contains two applications.

### Frontend

The frontend is a React application that runs on port:

```text
3000
```

### Backend

The backend is a Node.js/Express application that runs on port:

```text
8080
```

Keeping the frontend and backend separate allows them to be built, containerized, and deployed independently.

---

# How to Run the Application Locally

## Prerequisites

Make sure the following are installed:

- Git
- Node.js
- npm
- Docker

## 1. Clone the Repository

```bash
git clone git@github.com:Barrett34/devops-tech-challenge1.git
cd devops-tech-challenge1
```

## 2. Run the Backend

From the project directory:

```bash
cd backend
npm ci
npm start
```

The `npm start` command runs:

```text
node index.js
```

The backend listens on port:

```text
8080
```

## 3. Run the Frontend

Open another terminal from the project directory:

```bash
cd frontend
npm ci
npm start
```

The frontend starts using the React development server and listens on port:

```text
3000
```

Open the application in a browser at:

```text
http://localhost:3000
```

---

# Running with Docker

Both applications can also be run as Docker containers.

From the root of the repository, build the backend image:

```bash
docker build -t techchallenge1-backend ./backend
```

Build the frontend image:

```bash
docker build -t techchallenge1-frontend ./frontend
```

Run the backend container:

```bash
docker run -p 8080:8080 techchallenge1-backend
```

Open another terminal and run the frontend container:

```bash
docker run -p 3000:3000 techchallenge1-frontend
```

Open:

```text
http://localhost:3000
```

in a browser.

---

# Docker

The frontend and backend each have their own Dockerfile:

```text
frontend/Dockerfile
backend/Dockerfile
```

Docker packages the application code and dependencies into images that can run consistently locally or in AWS.

---

# Infrastructure as Code with Terraform

Terraform was used to create and manage the AWS infrastructure for the application.

The infrastructure includes resources such as:

- ECR repositories
- ECS cluster
- ECS task definitions
- ECS services
- VPC networking resources
- Security groups
- Application Load Balancer
- Target groups

A typical Terraform workflow is:

```bash
terraform init
terraform plan
terraform apply
```

Using Terraform makes the infrastructure repeatable and allows infrastructure changes to be managed as code.

---

# Amazon ECR

Two Amazon Elastic Container Registry repositories are used:

```text
techchallenge1-backend
techchallenge1-frontend
```

The CI/CD pipelines build the Docker images and push them to ECR.

Amazon ECS then pulls the images from ECR when deploying new containers.

---

# Amazon ECS and Fargate

Amazon ECS is used to orchestrate the application containers.

AWS Fargate is used as the launch type, which allows the application containers to run without manually managing EC2 instances for the application workload.

Separate ECS services are used for the frontend and backend.

---

# Application Load Balancer

An AWS Application Load Balancer provides the public entry point to the application.

The load balancer receives incoming HTTP traffic and routes requests to the ECS application through its configured target groups.

This allows users to access the application without connecting directly to individual ECS tasks.

---

# Jenkins CI/CD Pipeline

Jenkins was installed on an Ubuntu EC2 instance.

The Jenkins server connects to the GitHub repository and reads the project's `Jenkinsfile`.

The Jenkins deployment flow is:

```text
GitHub
   |
   v
Jenkins
   |
   v
Build Docker Images
   |
   v
Amazon ECR
   |
   v
Amazon ECS
   |
   v
AWS Fargate
```

The Jenkins pipeline performs the following steps:

1. Checks out the source code.
2. Builds the backend Docker image.
3. Builds the frontend Docker image.
4. Tags the Docker images.
5. Authenticates with Amazon ECR.
6. Pushes the images to ECR.
7. Updates the ECS services.
8. Waits for the ECS services to become stable.

The Jenkins EC2 instance uses an IAM role to communicate with the required AWS services.

---

# GitHub Actions / GitOps Pipeline

I also implemented a GitOps-style deployment using GitHub Actions.

The workflow is stored at:

```text
.github/workflows/deploy-ecs.yml
```

The workflow is triggered by changes pushed to the:

```text
gitops
```

branch.

The deployment flow is:

```text
git push
   |
   v
GitHub Actions
   |
   v
AWS OIDC Authentication
   |
   v
Build Docker Images
   |
   v
Push Images to ECR
   |
   v
Update ECS Services
   |
   v
AWS Fargate Deployment
```

The GitHub Actions workflow:

1. Checks out the repository.
2. Authenticates with AWS.
3. Logs into Amazon ECR.
4. Builds the backend Docker image.
5. Builds the frontend Docker image.
6. Tags the Docker images.
7. Pushes the images to ECR.
8. Deploys the backend to ECS.
9. Deploys the frontend to ECS.
10. Waits for the ECS deployment to become stable.

---

# AWS Authentication with OIDC

GitHub Actions authenticates with AWS using OpenID Connect (OIDC).

An AWS IAM OIDC identity provider was configured for GitHub Actions, and an IAM role allows the authorized GitHub repository to assume the role during the deployment workflow.

This allows GitHub Actions to obtain temporary AWS credentials instead of storing long-term AWS access keys in the GitHub repository.

The trust relationship is restricted to the project's GitHub repository and `gitops` branch.

---

# CI/CD Comparison

This project demonstrates two approaches to CI/CD.

## Jenkins

```text
GitHub -> Jenkins -> Docker -> ECR -> ECS
```

Jenkins runs on an EC2 instance and manages the deployment pipeline.

## GitHub Actions

```text
GitHub -> GitHub Actions -> Docker -> ECR -> ECS
```

GitHub Actions runs the deployment workflow directly from the repository and authenticates with AWS through OIDC.

Both methods successfully deploy the application to the AWS ECS environment.

---

# Deployment Verification

The GitHub Actions deployment successfully completed:

```text
Checkout repository             SUCCESS
Configure AWS credentials       SUCCESS
Login to Amazon ECR             SUCCESS
Build backend image             SUCCESS
Build frontend image            SUCCESS
Tag Docker images               SUCCESS
Push images to ECR              SUCCESS
Deploy backend to ECS           SUCCESS
Deploy frontend to ECS          SUCCESS
Wait for ECS deployment         SUCCESS
```

The application was then successfully accessed through the AWS Application Load Balancer.

This verified the complete deployment path:

```text
GitHub
   |
   v
GitHub Actions
   |
   v
Amazon ECR
   |
   v
Amazon ECS / Fargate
   |
   v
Application Load Balancer
   |
   v
Browser
```

---

# Troubleshooting

## Docker Port Conflict

During local testing, a Node.js process was already using one of the application ports.

I resolved the issue by stopping the existing process before starting the Docker container.

## Jenkins GitHub Authentication

Jenkins initially had trouble accessing the private GitHub repository.

I configured SSH authentication so Jenkins could securely access the repository.

## GitHub Actions OIDC Authentication

The GitHub Actions workflow initially failed while trying to assume the AWS IAM role through OIDC.

I troubleshot the IAM trust relationship and updated the trust policy so the authorized repository and `gitops` branch could assume the AWS role.

After correcting the trust relationship, the AWS authentication step completed successfully.

## ECS Deployment Verification

The pipelines wait for the ECS services to reach a stable state before reporting a successful deployment.

This verifies that the updated containers successfully started in ECS.

---

# What I Learned

This project gave me hands-on experience building an end-to-end cloud deployment pipeline.

I learned how Docker, Terraform, Jenkins, GitHub Actions, Amazon ECR, Amazon ECS, AWS Fargate, IAM, OIDC, and load balancing work together.

I also gained experience troubleshooting Docker port conflicts, GitHub authentication, AWS IAM permissions, OIDC trust relationships, and ECS deployments.

The project helped me understand how a code change can move from a GitHub repository through an automated CI/CD pipeline and ultimately become a running containerized application in AWS.