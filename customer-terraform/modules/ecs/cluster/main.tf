# main.tf
resource "aws_secretsmanager_secret" "cluster" {
  for_each                = var.cluster_map
  name                    = "${var.customer}-${var.environment}-${each.key}-ecs"
  description             = "Secrets for ${each.key} ECS services"
  tags                    = merge(var.tags, { Name = "${each.key}-secrets" })
  recovery_window_in_days = 0 # Disable recovery to allow immediate deletion

  lifecycle {
    ignore_changes = [policy] # Preserve external policy modifications
  }
}

resource "aws_service_discovery_http_namespace" "namespace" {
  for_each    = var.cluster_map
  name        = "${var.customer}-${var.environment}-${each.key}-ecs"
  description = "Service discovery for ${each.key} cluster"
  tags        = var.tags
}

module "waf_alb" {
  source      = "../../waf"
  for_each    = var.cluster_map
  deploy      = var.waf ? true : false
  customer    = var.customer
  environment = var.environment
  name        = "${var.customer}-${var.environment}-${each.key}-ecs"
  scope       = "REGIONAL"
  tags        = var.tags
}

module "alb-external" {
  source  = "terraform-aws-modules/alb/aws"
  version = "= 9.16"

  # Only include clusters that have external defaults
  for_each = { for key, value in var.cluster_map : key => value if contains(keys(local.cluster_external_defaults), key) }

  name = "${var.customer}-${var.environment}-${each.key}-alb-external"

  # Basic Configuration
  load_balancer_type = "application"
  internal           = false

  vpc_id  = var.vpc_map[var.environment].vpc_id
  subnets = var.vpc_map[var.environment].public_subnets

  enable_deletion_protection = false

  associate_web_acl = var.waf
  web_acl_arn       = var.waf ? module.waf_alb[each.key].id : null

  security_group_ingress_rules = {
    all_http = {
      from_port   = 80
      to_port     = 80
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
    all_https = {
      from_port   = 443
      to_port     = 443
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }

  security_group_egress_rules = {
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }

  listeners = {
    main_listener = {
      port            = var.cdn ? 80 : 443
      protocol        = var.cdn ? "HTTP" : "HTTPS"
      certificate_arn = var.cdn ? null : var.certificate_arn
      forward = {
        target_group_key = local.cluster_external_defaults[each.key].default_service
      }
      rules = local.external_rules[each.key]
    }
  }
  target_groups = local.target_groups[each.key]

}

resource "aws_lb_listener" "redirect" {

  for_each = var.cdn ? {} : { for key, value in var.cluster_map : key => value if contains(keys(local.cluster_external_defaults), key) }

  load_balancer_arn = module.alb-external[each.key].arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

module "alb-internal" {
  source  = "terraform-aws-modules/alb/aws"
  version = "= 9.16"

  for_each = { for key, value in var.cluster_map : key => value if contains(keys(local.cluster_internal_defaults), key) }

  name = "${var.customer}-${var.environment}-${each.key}-alb-internal"

  load_balancer_type = "application"
  internal           = true

  vpc_id  = var.vpc_map[var.environment].vpc_id
  subnets = var.vpc_map[var.environment].private_subnets

  enable_deletion_protection = false

  security_group_ingress_rules = {
    all_http = {
      from_port   = 80
      to_port     = 80
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
    all_https = {
      from_port   = 443
      to_port     = 443
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
  security_group_egress_rules = {
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }

  listeners = {
    ex-http-https-redirect = {
      port     = 80
      protocol = "HTTP"
      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
    ex_https = {
      port            = 443
      protocol        = "HTTPS"
      certificate_arn = var.certificate_arn
      forward = {
        target_group_key = local.cluster_internal_defaults[each.key].default_service
      }
      rules = local.internal_rules[each.key]
    }
  }

  target_groups = local.target_groups[each.key]
}

module "ecs" {
  source  = "terraform-aws-modules/ecs/aws"
  version = "~> 5.2"

  for_each = var.cluster_map

  cluster_name = "${var.customer}-${var.environment}-${each.key}-ecs"
  tags         = merge(var.tags, { Environment = var.environment })

  # Cluster Configuration
  cluster_configuration = {
    execute_command_configuration = {
      logging = "OVERRIDE"
      log_configuration = {
        cloud_watch_log_group_name = "/aws/ecs/${var.customer}-${var.environment}-${each.key}-ecs"
      }
    }
  }

  fargate_capacity_providers = {
    FARGATE = {
      default_capacity_provider_strategy = {
        weight = 50
      }
    }
    FARGATE_SPOT = {
      default_capacity_provider_strategy = {
        weight = 50
      }
    }
  }

  services = local.services[each.key]
}

resource "aws_cloudwatch_log_group" "ecs_service_extra_log_groups" {
  for_each = local.extra_log_groups

  name = each.value.name != null ? each.value.name : null
  name_prefix = each.value.name_prefix != null ? each.value.name_prefix : (
    each.value.name == null ? "${each.value.name}-" : null
  )
  retention_in_days = each.value.retention_in_days
  kms_key_id        = each.value.kms_key_id
  tags              = merge(var.tags, { Name = each.value.name })


}
