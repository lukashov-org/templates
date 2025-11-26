provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Creator = "Terraform"
    }
  }
  assume_role {
    role_arn     = "arn:aws:iam::${var.account_id}:role/${var.customer}-devops-terraform"
    session_name = "${var.customer}-devops-terraform"
  }
}
