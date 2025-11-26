module "vpc_peerings" {
  source   = "../../modules/netbridge/vpc_peerings"
  for_each = var.netbridge_map
  route_table_ids = try(concat(var.vpc_map[each.key]["database_route_table_ids"],
    var.vpc_map[each.key]["private_route_table_ids"],
    var.vpc_map[each.key]["intra_route_table_ids"],
  var.vpc_map[each.key]["elasticache_route_table_ids"]), [])
  routes = each.value.vpc_peerings
}

module "transit_gateways" {
  source   = "../../modules/netbridge/transit_gateways"
  for_each = var.netbridge_map
  route_table_ids = try(concat(var.vpc_map[each.key]["database_route_table_ids"],
    var.vpc_map[each.key]["private_route_table_ids"],
    var.vpc_map[each.key]["intra_route_table_ids"],
  var.vpc_map[each.key]["elasticache_route_table_ids"]), [])
  routes = each.value.transit_gateways
}

