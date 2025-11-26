module "cluster" {
  source              = "terraform-aws-modules/rds-aurora/aws"
  for_each            = var.cluster_map
  name                = "${var.customer}-${var.environment}-${each.key}-aurora"
  engine              = each.value.engine
  engine_version      = each.value.engine_version
  instance_class      = each.value.instance_class
  snapshot_identifier = each.value.snapshot_identifier
  instances = contains(["prod", "prd"], var.environment) ? {
    one = {}
    two = {}
    } : {
    one = {}
  }
  db_cluster_parameter_group_family    = "${each.value.engine}${each.value.engine_version}"
  vpc_id                               = var.vpc_map[var.environment].vpc_id
  master_username                      = var.customer
  port                                 = length(regexall("mysql", each.value.engine)) > 0 ? "3306" : length(regexall("psql|post", each.value.engine)) > 0 ? "5432" : "default"
  cluster_monitoring_interval          = "60"
  iam_role_name                        = "${var.customer}-${var.environment}-${each.key}-aurora"
  iam_database_authentication_enabled  = true
  create_monitoring_role               = true
  create_db_subnet_group               = true
  apply_immediately                    = true
  cluster_performance_insights_enabled = true
  create_db_cluster_parameter_group    = true
  storage_encrypted                    = true
  subnets                              = var.vpc_map[var.environment].database_subnets
  vpc_security_group_ids               = [aws_security_group.this[each.key].id]
  deletion_protection                  = contains(["prod", "prd"], var.environment)
  skip_final_snapshot                  = contains(["prod", "prd"], var.environment)
  autoscaling_enabled                  = contains(["prod", "prd"], var.environment)
  backup_retention_period              = 7
  preferred_backup_window              = "03:00-04:00"
  preferred_maintenance_window         = "sun:05:00-sun:06:00"
}


resource "aws_security_group" "this" {
  for_each    = var.cluster_map
  name        = "${var.customer}-${var.environment}-${each.key}-aurora"
  description = "${var.customer}-${var.environment}-${each.key}-aurora"
  vpc_id      = var.vpc_map[var.environment].vpc_id
  ingress {
    description = each.value.engine
    from_port   = length(regexall("mysql", each.value.engine)) > 0 ? "3306" : length(regexall("psql|post", each.value.engine)) > 0 ? "5432" : 0
    to_port     = length(regexall("mysql", each.value.engine)) > 0 ? "3306" : length(regexall("psql|post", each.value.engine)) > 0 ? "5432" : 0
    protocol    = "tcp"
    cidr_blocks = concat(var.vpc_map[var.environment].private_subnets_cidr_blocks, [var.vpn_cidr])
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "${var.customer}-${var.environment}-${each.key}-aurora"
  }
}
