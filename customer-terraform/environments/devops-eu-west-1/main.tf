## ECR

module "ecr" {
  source = "../../modules/ecr"

  # ECR
  accounts         = [248189927682]
  ecr_repositories = ["application1", "application2"]

  # GitHub
  organization = "2bcloud-io"
  repos        = ["customer-application"]
  github       = true
}
