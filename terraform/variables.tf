# Store the AWS region as a variable so it can be changed 
# without editing the Terraform files

variable "aws_region" {
  description = "AWS region used for the tech challenge"
  type        = string
}