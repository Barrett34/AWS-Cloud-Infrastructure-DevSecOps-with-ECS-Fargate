pipeline {

    // Run this pipeline on the Jenkins server.
    agent any

    // Prevent Jenkins from automatically checking out the repo
    // because we will do it ourselves in the Checkout stage.
    options {
        skipDefaultCheckout(true)
    }

    // Variables that will be reused throughout the pipeline.
    environment {

        // AWS region where Tech Challenge 1 resources are running.
        AWS_REGION = 'us-east-2'

        // AWS account that owns the ECR and ECS resources.
        AWS_ACCOUNT_ID = '190771706951'

        // Address of our private Amazon ECR registry.
        ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

        // ECR repository names.
        FRONTEND_REPO = 'techchallenge1-frontend'
        BACKEND_REPO  = 'techchallenge1-backend'

        // ECS resources created by Terraform.
        ECS_CLUSTER = 'techchallenge1-cluster'

        FRONTEND_SERVICE = 'techchallenge1-frontend-service'
        BACKEND_SERVICE  = 'techchallenge1-backend-service'
    }

    stages {

        stage('Checkout') {
            steps {

                // Download the latest application code from
                // the GitHub repository configured in Jenkins.
                checkout scm
            }
        }


        stage('Verify Tools') {
            steps {

                // Verify that Jenkins can access Docker
                // and the AWS CLI before starting the deployment.
                sh 'docker --version'
                sh 'aws --version'
                sh 'trivy --version'
            }
        }


        stage('Build Backend Image') {
            steps {

                // Build a new Docker image from backend/Dockerfile.
                sh '''
                    docker build \
                    -t "$BACKEND_REPO:latest" \
                    ./backend
                '''
            }
        }


        stage('Build Frontend Image') {
            steps {

                // Build a new Docker image from frontend/Dockerfile.
                sh '''
                    docker build \
                    -t "$FRONTEND_REPO:latest" \
                    ./frontend
                '''
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh '''
                    set -e

                    echo "Scanning backend Docker image..."
                    trivy image \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        "$BACKEND_REPO:latest"

                    echo "Scanning frontend Docker image..."
                    trivy image \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        "$FRONTEND_REPO:latest"

                    echo "Both Docker images passed security scanning."
                '''
            }
        }

        stage('Tag Docker Images') {
            steps {

                // Add the full ECR repository address to each image.
                // This tells Docker where each image will be pushed.
                sh '''
                    docker tag \
                    "$BACKEND_REPO:latest" \
                    "$ECR_REGISTRY/$BACKEND_REPO:latest"

                    docker tag \
                    "$FRONTEND_REPO:latest" \
                    "$ECR_REGISTRY/$FRONTEND_REPO:latest"
                '''
            }
        }

        stage('Approve AWS Deployment') {
    steps {
        timeout(time: 30, unit: 'MINUTES') {
            input message: 'Approve pushing Docker images to ECR and deploying to AWS ECS?',
                  ok: 'Approve Deployment',
                  submitter: 'admin'
        }
    }
}

        stage('Login to Amazon ECR') {
            steps {

                // Get a temporary ECR authentication token from AWS
                // and use it to log Docker into our private ECR registry.
                sh '''
                    aws ecr get-login-password --region "$AWS_REGION" | \
                    docker login \
                    --username AWS \
                    --password-stdin "$ECR_REGISTRY"
                '''
            }
        }


        stage('Push Images to ECR') {
            steps {

                // Upload the new backend and frontend images
                // into the ECR repositories created with Terraform.
                sh '''
                    docker push \
                    "$ECR_REGISTRY/$BACKEND_REPO:latest"

                    docker push \
                    "$ECR_REGISTRY/$FRONTEND_REPO:latest"
                '''
            }
        }


        stage('Deploy Backend to ECS') {
            steps {

                // Tell ECS to replace the currently running backend task.
                // The replacement task will pull the newest :latest
                // backend image from ECR.
                sh '''
                    aws ecs update-service \
                    --cluster "$ECS_CLUSTER" \
                    --service "$BACKEND_SERVICE" \
                    --force-new-deployment \
                    --region "$AWS_REGION" \
                    --no-cli-pager
                '''
            }
        }


        stage('Deploy Frontend to ECS') {
            steps {

                // Tell ECS to replace the currently running frontend task
                // with a task using the newest frontend image from ECR.
                sh '''
                    aws ecs update-service \
                    --cluster "$ECS_CLUSTER" \
                    --service "$FRONTEND_SERVICE" \
                    --force-new-deployment \
                    --region "$AWS_REGION" \
                    --no-cli-pager
                '''
            }
        }


        stage('Wait for ECS Deployment') {
            steps {

                // Wait until both ECS services have completed
                // their deployments and become stable.
                sh '''
                    aws ecs wait services-stable \
                    --cluster "$ECS_CLUSTER" \
                    --services "$BACKEND_SERVICE" "$FRONTEND_SERVICE" \
                    --region "$AWS_REGION"
                '''
            }
        }
    }


    post {

        // Show a clear message when every stage completes.
        success {
            echo 'Tech Challenge 1 deployment completed successfully.'
        }

        // Show a clear message if any pipeline stage fails.
        failure {
            echo 'Tech Challenge 1 deployment failed. Check the stage logs above.'
        }
    }
}