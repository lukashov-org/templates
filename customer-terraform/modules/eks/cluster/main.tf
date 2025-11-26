resource "aws_secretsmanager_secret" "cluster" {
  for_each = var.cluster_map
  name     = "${var.customer}-${var.environment}-${each.key}-eks"
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0.1"

  for_each = var.cluster_map

  name               = "${var.customer}-${var.environment}-${each.key}-eks"
  kubernetes_version = each.value.cluster_version

  endpoint_public_access = each.value.eks_public_access

  enable_cluster_creator_admin_permissions = true

  compute_config = {
    enabled    = true
    node_pools = ["system", "general-purpose"]
  }

  node_iam_role_additional_policies = {
    CloudWatchAgentAdminPolicy = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy",
    EBS                        = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy",
    XRay                       = "arn:aws:iam::aws:policy/AWSXRayDaemonWriteAccess"
  }

  vpc_id = var.vpc_map[var.environment].vpc_id

  subnet_ids = var.vpc_map[var.environment].private_subnets

  access_entries = local.access_entries
  #
  tags = {
    Name        = "${var.customer}-${var.environment}-${each.key}-eks"
    Environment = var.environment
  }
}

module "pod_identity" {
  source          = "./pod_identity"
  for_each        = var.pod_identities
  clusters        = module.eks
  service_account = each.key
  namespace       = each.value.namespace
  statement       = each.value.statement
}

module "argocd" {
  source           = "./argocd"
  for_each         = var.cluster_map
  cluster_name     = "${var.customer}-${var.environment}-${each.key}-eks"
  region           = var.region
  role_arn         = var.role_arn
  argocd           = each.value.argocd
  app_of_apps_path = each.value.app_of_apps_path
}
