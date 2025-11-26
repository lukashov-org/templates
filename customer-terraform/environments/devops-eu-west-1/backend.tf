terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.89.0"
    }
  }
  backend "s3" {
    bucket         = "customer-devops-terraform"
    dynamodb_table = "customer-devops-terraform"
    key            = "customer-devops-eu-west-1-terraform"
    region         = "eu-west-1"
  }
}
