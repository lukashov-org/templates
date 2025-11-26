data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  vpc_azs = slice(data.aws_availability_zones.available.names, 0, var.vpc_number_of_azd)
  subnet_types = {
    public = {
      new_bits = 8
      tags     = { "kubernetes.io/role/elb" = 1 }
    }
    private = {
      new_bits = 4
    }
    database = {
      new_bits = 8
    }
    elasticache = {
      new_bits = 8
    }
    intra = {
      new_bits = 8
    }
  }
}

module "subnet_addrs" {
  source  = "hashicorp/subnets/cidr"
  version = "1.0.0"

  for_each = var.vpc_map

  base_cidr_block = format("10.%d.0.0/16", each.value.cidr_index)
  networks = flatten([
    for type, config in local.subnet_types : [
      for az in local.vpc_azs : {
        name     = "${type}-${substr(az, -1, 1)}" # e.g., "public-a"
        new_bits = config.new_bits
      }
    ] if each.value["${type}_subnets"] # Only create if enabled in vpc_map
  ])
}

# This module creates a VPC with public and private subnets, NAT gateways, and VPC endpoints.
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.21.0"

  for_each = var.vpc_map

  name = format("%s-%s-vpc", each.value.customer, each.key) # "${each.value.customer}-${each.key}-vpc"
  cidr = format("10.%d.0.0/16", each.value.cidr_index)

  azs = local.vpc_azs

  public_subnets      = each.value.public_subnets ? [for az in local.vpc_azs : module.subnet_addrs[each.key].network_cidr_blocks["public-${substr(az, -1, 1)}"]] : []
  private_subnets     = each.value.private_subnets ? [for az in local.vpc_azs : module.subnet_addrs[each.key].network_cidr_blocks["private-${substr(az, -1, 1)}"]] : []
  database_subnets    = each.value.database_subnets ? [for az in local.vpc_azs : module.subnet_addrs[each.key].network_cidr_blocks["database-${substr(az, -1, 1)}"]] : []
  elasticache_subnets = each.value.elasticache_subnets ? [for az in local.vpc_azs : module.subnet_addrs[each.key].network_cidr_blocks["elasticache-${substr(az, -1, 1)}"]] : []
  intra_subnets       = each.value.intra_subnets ? [for az in local.vpc_azs : module.subnet_addrs[each.key].network_cidr_blocks["intra-${substr(az, -1, 1)}"]] : []

  public_subnet_tags = { "kubernetes.io/role/elb" = "1" }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = "1" }

  create_database_subnet_group    = false
  create_elasticache_subnet_group = false

  enable_nat_gateway = true
  single_nat_gateway = false
  create_igw         = true

  tags = merge(var.tags,
    {
      vpc_module_version = var.vpc_module_version
  })
}

resource "aws_vpc_endpoint" "s3" {
  for_each = { for k, v in module.vpc : k => v if var.enable_s3_endpoint }

  vpc_id            = each.value.vpc_id
  service_name      = "com.amazonaws.${split(":", each.value.vpc_arn)[3]}.s3"
  vpc_endpoint_type = "Gateway"

  # Dynamically gather all route tables from the VPC
  route_table_ids = flatten([
    each.value.private_route_table_ids,
    each.value.database_route_table_ids,
    each.value.intra_route_table_ids,
    each.value.elasticache_route_table_ids,
    each.value.public_route_table_ids
  ])

  policy = var.s3_endpoint_policy

  tags = merge(
    var.tags,
    {
      Name               = "${each.key}-s3-endpoint"
      vpc_module_version = var.vpc_module_version
    }
  )
}