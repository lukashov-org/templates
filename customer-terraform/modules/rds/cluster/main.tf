locals {
  # Standardized tags for all resources
  tags = merge(
    {
      Terraform   = "true"
      Environment = var.environment
      Customer    = var.customer
    },
    var.default_tags
  )

  # Determine database port based on engine
  db_port_mapping = {
    mysql     = 3306
    postgres  = 5432
    oracle    = 1521
    sqlserver = 1433
  }

  # Map of logs to enable based on engine
  log_mapping = {
    mysql     = ["general", "slowquery"]
    psql      = ["iam-db-auth-error", "postgresql", "upgrade"]
    oracle    = []
    sqlserver = []
  }

  db_ports = {
    for key, config in var.cluster_map : key => try(
      local.db_port_mapping[lower(config.engine)],
      0
    )
  }
}

module "cluster" {
  source                                = "terraform-aws-modules/rds/aws"
  version                               = "6.12.0"
  for_each                              = var.cluster_map
  identifier                            = "${var.customer}-${var.environment}-${each.key}-rds"
  snapshot_identifier                   = each.value.snapshot_identifier
  engine                                = each.value.engine
  engine_version                        = each.value.engine_version
  instance_class                        = each.value.instance_class
  major_engine_version                  = each.value.major_engine_version
  family                                = "${each.value.engine}${each.value.major_engine_version}"
  allocated_storage                     = each.value.storage
  db_name                               = each.value.db_name
  max_allocated_storage                 = each.value.storage * 3
  username                              = var.customer
  port                                  = local.db_ports[each.key]
  monitoring_interval                   = "60"
  monitoring_role_name                  = "${var.customer}-${var.environment}-${each.key}-rds-monitoring"
  iam_database_authentication_enabled   = true
  create_db_parameter_group             = true
  create_monitoring_role                = true
  create_db_subnet_group                = true
  apply_immediately                     = var.environment != "prod" && var.environment != "prd"
  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  storage_encrypted                     = true
  subnet_ids                            = var.vpc_map[var.environment].database_subnets
  vpc_security_group_ids                = [aws_security_group.this[each.key].id]
  storage_type                          = "gp3"
  multi_az                              = contains(["prod", "prd"], var.environment)
  deletion_protection                   = contains(["prod", "prd"], var.environment)
  skip_final_snapshot                   = !contains(["prod", "prd"], var.environment)
  backup_retention_period               = 7
  backup_window                         = "03:00-04:00"
  maintenance_window                    = "sun:05:00-sun:06:00"
  enabled_cloudwatch_logs_exports       = contains(["postgress"], lower(each.value.engine)) ? local.log_mapping.psql : []
  tags                                  = local.tags
}

resource "aws_security_group" "this" {
  for_each    = var.cluster_map
  name        = "${var.customer}-${var.environment}-${each.key}-rds"
  description = "Security group for ${var.customer}-${var.environment}-${each.key}-rds"
  vpc_id      = var.vpc_map[var.environment].vpc_id
  tags        = merge(local.tags, { Name = "${var.customer}-${var.environment}-${each.key}-rds" })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "ingress" {
  for_each          = var.cluster_map
  description       = "Allow access to ${each.value.engine} database"
  type              = "ingress"
  from_port         = local.db_ports[each.key]
  to_port           = local.db_ports[each.key]
  protocol          = "tcp"
  cidr_blocks       = concat(var.vpc_map[var.environment].private_subnets_cidr_blocks, [var.vpn_cidr])
  security_group_id = aws_security_group.this[each.key].id
}

resource "aws_security_group_rule" "egress" {
  for_each          = var.cluster_map
  description       = "Allow all outbound traffic"
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.this[each.key].id
}