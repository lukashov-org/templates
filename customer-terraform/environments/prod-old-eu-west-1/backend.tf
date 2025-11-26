terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
  backend "s3" {
    bucket         = "customer-devops-terraform"
    dynamodb_table = "customer-devops-terraform"
    key            = "customer-prod-old-eu-west-1-terraform"
    region         = "eu-west-1"
  }
}
