# Tells terraform which provider is required/ being used
# The AWS provider allows Terraform to create and manage AWS resources

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Tells Terraform which AWS region we are deploying infrastructure to
provider "aws" {
  region = var.aws_region
}