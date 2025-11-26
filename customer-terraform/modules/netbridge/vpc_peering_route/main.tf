resource "aws_route" "r" {
  for_each                  = var.routes
  route_table_id            = var.route_table_id
  destination_cidr_block    = each.key
  vpc_peering_connection_id = each.value
}
