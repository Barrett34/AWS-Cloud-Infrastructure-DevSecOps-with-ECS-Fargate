
pipeline {

    agent any

    options {
        skipDefaultCheckout(true)
    }

    environment {

        // AWS Configuration
        AWS_REGION = 'us-east-2'
        AWS_ACCOUNT_ID = '190771706951'

        ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

        // ECR Repositories
        FRONTEND_REPO = 'techchallenge1-frontend'
        BACKEND_REPO  = 'techchallenge1-backend'

        // ECS Configuration
        ECS_CLUSTER = 'techchallenge1-cluster'

        FRONTEND_SERVICE = 'techchallenge1-frontend-service'
        BACKEND_SERVICE  = 'techchallenge1-backend-service'

        // Unique Docker image tag
        IMAGE_TAG = "${env.JOB_BASE_NAME}-${env.BUILD_NUMBER}"
    }

    stages {

        // ====================================================
        // CHECKOUT
        // ====================================================

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        // ====================================================
        // VERIFY REQUIRED TOOLS
        // ====================================================

        stage('Verify Tools') {
            steps {
                sh 'docker --version'
                sh 'aws --version'
                sh 'trivy --version'
                sh 'jq --version'
            }
        }

        // ====================================================
        // SEMGREP SOURCE CODE SECURITY SCAN
        // ====================================================

        stage('Semgrep SAST Scan') {
            steps {
                sh '''
                    docker run --rm \
                        -v "$WORKSPACE:/src" \
                        -w /src \
                        semgrep/semgrep:latest \
                        semgrep scan --config auto --error .
                '''
            }
        }

        // ====================================================
        // TERRAFORM INFRASTRUCTURE SECURITY SCAN
        // ====================================================

        stage('Terraform Security Scan') {
            steps {
                sh '''
                    set -e

                    echo "Scanning Terraform infrastructure..."

                    trivy config \
                        --scanners misconfig \
                        --severity HIGH,CRITICAL \
                        --exit-code 0 \
                        ./terraform

                    echo "Terraform security scan completed."
                '''
            }
        }

        // ====================================================
        // BUILD BACKEND DOCKER IMAGE
        // ====================================================

        stage('Build Backend Image') {
            steps {
                sh '''
                    docker build \
                        -t "$BACKEND_REPO:$IMAGE_TAG" \
                        ./backend
                '''
            }
        }

        // ====================================================
        // BUILD FRONTEND DOCKER IMAGE
        // ====================================================

        stage('Build Frontend Image') {
            steps {
                sh '''
                    docker build \
                        -t "$FRONTEND_REPO:$IMAGE_TAG" \
                        ./frontend
                '''
            }
        }

        // ====================================================
        // TRIVY CONTAINER IMAGE SECURITY SCANNING
        // ====================================================

        stage('Trivy Security Scan') {
            steps {
                sh '''
                    set -e

                    echo "Scanning backend Docker image..."

                    trivy image \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        "$BACKEND_REPO:$IMAGE_TAG"

                    echo "Scanning frontend Docker image..."

                    trivy image \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        "$FRONTEND_REPO:$IMAGE_TAG"

                    echo "Both images passed security scanning."
                '''
            }
        }

        // ====================================================
        // TAG DOCKER IMAGES FOR AMAZON ECR
        // ====================================================

        stage('Tag Docker Images') {
            steps {
                sh '''
                    docker tag \
                        "$BACKEND_REPO:$IMAGE_TAG" \
                        "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"

                    docker tag \
                        "$FRONTEND_REPO:$IMAGE_TAG" \
                        "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"
                '''
            }
        }

        // ====================================================
        // MANUAL APPROVAL BEFORE AWS DEPLOYMENT
        // ====================================================

        stage('Approve AWS Deployment') {
            steps {
                timeout(time: 30, unit: 'MINUTES') {
                    input(
                        message: 'Approve pushing Docker images to ECR and deploying to AWS ECS?',
                        ok: 'Approve Deployment',
                        submitter: 'admin'
                    )
                }
            }
        }

        // ====================================================
        // AUTHENTICATE WITH AMAZON ECR
        // ====================================================

        stage('Login to Amazon ECR') {
            steps {
                sh '''
                    aws ecr get-login-password \
                        --region "$AWS_REGION" |
                    docker login \
                        --username AWS \
                        --password-stdin "$ECR_REGISTRY"
                '''
            }
        }

        // ====================================================
        // PUSH DOCKER IMAGES TO AMAZON ECR
        // ====================================================

        stage('Push Images to ECR') {
            steps {
                sh '''
                    docker push \
                        "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"

                    docker push \
                        "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"
                '''
            }
        }

        // ====================================================
        // DEPLOY BACKEND TO ECS FARGATE
        // ====================================================

        stage('Deploy Backend to ECS') {
            steps {
                sh '''
                    set -e

                    TASK_DEF_ARN=$(aws ecs describe-services \
                        --cluster "$ECS_CLUSTER" \
                        --services "$BACKEND_SERVICE" \
                        --region "$AWS_REGION" \
                        --query 'services[0].taskDefinition' \
                        --output text)

                    aws ecs describe-task-definition \
                        --task-definition "$TASK_DEF_ARN" \
                        --region "$AWS_REGION" \
                        --query 'taskDefinition' \
                        --output json > backend-task-definition.json

                    jq --arg IMAGE "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG" \
                        '(.containerDefinitions[] | select(.name == "backend") | .image) = $IMAGE
                        | del(.taskDefinitionArn, .revision, .status,
                            .requiresAttributes, .compatibilities,
                            .registeredAt, .registeredBy)' \
                        backend-task-definition.json > backend-task-definition-new.json

                    NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
                        --cli-input-json file://backend-task-definition-new.json \
                        --region "$AWS_REGION" \
                        --query 'taskDefinition.taskDefinitionArn' \
                        --output text)

                    aws ecs update-service \
                        --cluster "$ECS_CLUSTER" \
                        --service "$BACKEND_SERVICE" \
                        --task-definition "$NEW_TASK_DEF_ARN" \
                        --region "$AWS_REGION" \
                        --no-cli-pager \
                        --desired-count 1
                '''
            }
        }

        // ====================================================
        // DEPLOY FRONTEND TO ECS FARGATE
        // ====================================================

        stage('Deploy Frontend to ECS') {
            steps {
                sh '''
                    set -e

                    TASK_DEF_ARN=$(aws ecs describe-services \
                        --cluster "$ECS_CLUSTER" \
                        --services "$FRONTEND_SERVICE" \
                        --region "$AWS_REGION" \
                        --query 'services[0].taskDefinition' \
                        --output text)

                    aws ecs describe-task-definition \
                        --task-definition "$TASK_DEF_ARN" \
                        --region "$AWS_REGION" \
                        --query 'taskDefinition' \
                        --output json > frontend-task-definition.json

                    jq --arg IMAGE "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG" \
                        '(.containerDefinitions[] | select(.name == "frontend") | .image) = $IMAGE
                        | del(.taskDefinitionArn, .revision, .status,
                            .requiresAttributes, .compatibilities,
                            .registeredAt, .registeredBy)' \
                        frontend-task-definition.json > frontend-task-definition-new.json

                    NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
                        --cli-input-json file://frontend-task-definition-new.json \
                        --region "$AWS_REGION" \
                        --query 'taskDefinition.taskDefinitionArn' \
                        --output text)

                    aws ecs update-service \
                        --cluster "$ECS_CLUSTER" \
                        --service "$FRONTEND_SERVICE" \
                        --task-definition "$NEW_TASK_DEF_ARN" \
                        --region "$AWS_REGION" \
                        --no-cli-pager \
                        --desired-count 1
                '''
            }
        }

        // ====================================================
        // VERIFY ECS DEPLOYMENT STABILITY
        // ====================================================

        stage('Wait for ECS Deployment') {
            steps {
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

        success {
            echo 'Tech Challenge 1 pipeline completed successfully.'
        }

        failure {
            echo 'Tech Challenge 1 pipeline failed. Review Jenkins logs.'
        }
    }
}
