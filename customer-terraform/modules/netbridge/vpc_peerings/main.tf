module "route" {
  source         = "../vpc_peering_route"
  for_each       = toset(var.route_table_ids)
  route_table_id = each.value
  routes         = var.routes
}
