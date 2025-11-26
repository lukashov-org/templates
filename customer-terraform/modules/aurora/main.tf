module "cluster" {
  source      = "./cluster"
  for_each    = var.aurora_map
  vpc_map     = var.vpc_map
  customer    = var.customer
  vpn_cidr    = var.vpn_cidr
  environment = each.key
  cluster_map = each.value
}
