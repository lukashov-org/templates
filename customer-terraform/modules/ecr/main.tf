module "github" {
  source       = "./github"
  count        = var.github ? 1 : 0
  organization = var.organization
  repos        = var.repos
}

module "ecr" {
  source                      = "terraform-aws-modules/ecr/aws"
  for_each                    = toset(var.ecr_repositories)
  repository_name             = each.key
  repository_read_access_arns = [for account in var.accounts : "arn:aws:iam::${account}:root"]
  repository_lifecycle_policy = jsonencode({
    rules = [
      {
        rulePriority = 1,
        description  = "Keep last 10 images",
        selection = {
          tagStatus     = "tagged",
          tagPrefixList = ["v"],
          countType     = "imageCountMoreThan",
          countNumber   = 10
        },
        action = {
          type = "expire"
        }
      }
    ]
  })
}