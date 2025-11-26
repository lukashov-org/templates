module "cluster" {
  source         = "./cluster"
  for_each       = var.eks_map
  vpc_map        = var.vpc_map
  customer       = var.customer
  environment    = each.key
  cluster_map    = each.value
  kubectl_access = var.kubectl_access
  pod_identities = var.pod_identities
  region         = var.region
  role_arn       = var.role_arn
}
