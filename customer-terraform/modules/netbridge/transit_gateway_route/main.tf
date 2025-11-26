resource "aws_route" "r" {
  for_each               = var.routes
  route_table_id         = var.route_table_id
  destination_cidr_block = each.key
  transit_gateway_id     = each.value
}