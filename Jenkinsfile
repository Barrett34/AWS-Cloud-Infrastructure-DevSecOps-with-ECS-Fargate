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
        
        // Unique image tag for this Jenkins job and build
        IMAGE_TAG = "${env.JOB_BASE_NAME}-${env.BUILD_NUMBER}"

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
                // Verify jq is installed for ECS task definition updates.
                sh 'jq --version'
            }
        }

        /*
        * Semgrep SAST Security Scan
        *
        * Purpose:
        * - Analyze frontend and backend source code.
        * - Identify potential security vulnerabilities.
        * - Fail the pipeline when findings violate the scan policy.
        * - Run before Docker images are built.
        */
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


        stage('Build Backend Image') {
            steps {

                // Build the backend image with a unique Jenkins build tag.
                sh '''
                    docker build \
                    -t "$BACKEND_REPO:$IMAGE_TAG" \
                    ./backend
                '''
            }
        }


        stage('Build Frontend Image') {
            steps {

                // Build the frontend image with a unique Jenkins build tag.
                sh '''
                    docker build \
                    -t "$FRONTEND_REPO:$IMAGE_TAG" \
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
                        "$BACKEND_REPO:$IMAGE_TAG"

                    echo "Scanning frontend Docker image..."
                    trivy image \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        "$FRONTEND_REPO:$IMAGE_TAG"

                    echo "Both Docker images passed security scanning."
                '''
            }
        }

        stage('Tag Docker Images') {
            steps {

                // Tag both images with the Jenkins build number
                // before pushing them to Amazon ECR.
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

                // Push versioned Docker images to Amazon ECR.
                // Each image uses its Jenkins build number.
                sh '''
                    docker push \
                    "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"

                    docker push \
                    "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"
                '''
            }
        }


        stage('Deploy Backend to ECS') {
            steps {

                // Retrieve the current ECS task definition.
                // Replace the backend image with the current Jenkins build.
                // Register a new revision and update the ECS service.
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


        stage('Deploy Frontend to ECS') {
            steps {

                // Retrieve the current frontend ECS task definition.
                // Update the image to match the Jenkins build number.
                // Register a new revision and deploy it to ECS.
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
                        -- desired-count 1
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