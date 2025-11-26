module "cluster" {
  source          = "./cluster"
  for_each        = var.ecs_map
  vpc_map         = var.vpc_map
  customer        = var.customer
  environment     = each.key
  cluster_map     = each.value
  region          = var.region
  waf             = var.waf
  cdn             = var.cdn
  certificate_arn = var.certificate_arn
}
