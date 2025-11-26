locals {
  # Service Configuration
  services = {
    for cluster, svc in var.cluster_map : cluster => {
      for name, config in svc : name => {
        cpu                      = config.cpu
        memory                   = config.memory
        autoscaling_min_capacity = config.min_tasks
        autoscaling_max_capacity = coalesce(try(config.max_tasks, null), config.min_tasks * 10)
        desired_count            = config.min_tasks
        capacity_provider_strategy = [
          { capacity_provider = "FARGATE_SPOT", weight = config.spot_percentage },
          { capacity_provider = "FARGATE", weight = 100 - config.spot_percentage }
        ]
        runtime_platform = {
          cpu_architecture        = config.graviton ? "ARM64" : "X86_64"
          operating_system_family = "LINUX"
        }
        container_definitions = {
          (name) = {
            image      = config.image
            command    = config.command
            entrypoint = config.entrypoint
            essential  = true
            port_mappings = [{
              name          = name
              containerPort = config.port
              protocol      = "tcp"
            }]
            enable_cloudwatch_logging = true
            readonly_root_filesystem  = false
            secrets = [for secret in config.secrets : {
              name      = secret.name
              valueFrom = secret.valueFrom
            }]
            environment  = config.environment
            health_check = coalesce(config.health_command, {})
            log_configuration = {
              logDriver = "awslogs"
              options = {
                awslogs-group         = "/aws/ecs/${var.customer}-${var.environment}-${name}-ecs"
                awslogs-stream-prefix = "ecs"
                awslogs-region        = var.region
                awslogs-create-group  = "true"
              }
            }
          }
        }
        tasks_iam_role_statements = config.permissions
        task_exec_iam_statements = {
          statement = {
            effect    = "Allow"
            actions   = ["logs:CreateLogGroup"]
            resources = ["*"]
          }
        }
        service_connect_configuration = {
          namespace = aws_service_discovery_http_namespace.namespace[cluster].name
          service = {
            client_alias = {
              port     = config.port
              dns_name = name
            }
            port_name      = name
            discovery_name = name
          }
        }
        load_balancer = {
          (name) = {
            target_group_arn = config.internal ? module.alb-internal[cluster].target_groups[name].arn : module.alb-external[cluster].target_groups[name].arn
            container_name   = name
            container_port   = config.port
          }
        }
        subnet_ids = var.vpc_map[var.environment].private_subnets
        security_group_rules = {
          alb_public_ingress = {
            type        = "ingress"
            from_port   = config.port
            to_port     = config.port
            protocol    = "tcp"
            cidr_blocks = var.vpc_map[var.environment].public_subnets_cidr_blocks
            description = "Allow public subnet access to ALB for service ${name} in cluster ${cluster}"
          },
          alb_private_ingress = {
            type        = "ingress"
            from_port   = config.port
            to_port     = config.port
            protocol    = "tcp"
            cidr_blocks = var.vpc_map[var.environment].private_subnets_cidr_blocks
            description = "Allow private subnet access to ALB for service ${name} in cluster ${cluster}"
          }
          egress_all = {
            type        = "egress"
            from_port   = 0
            to_port     = 0
            protocol    = "-1"
            cidr_blocks = ["0.0.0.0/0"]
          }
        }
      }
    }
  }
  target_groups = {
    for cluster, svc in var.cluster_map : cluster => {
      for name, config in svc : name => {
        backend_protocol                  = "HTTP"
        backend_port                      = config.port
        target_type                       = "ip"
        deregistration_delay              = 5
        load_balancing_cross_zone_enabled = true
        health_check = {
          enabled             = true
          healthy_threshold   = 5
          interval            = 30
          path                = lookup(config, "health_path", "/")
          matcher             = try(config.health_path != null ? "200" : "200-499", "200-499")
          port                = "traffic-port"
          protocol            = "HTTP"
          timeout             = 10
          unhealthy_threshold = 2
        }
        create_attachment = false
      }
    }
  }

  # Internal/External Service Routing
  cluster_internal_defaults = {
    for cluster, services in var.cluster_map : cluster => {
      default_service = keys({ for k, v in services : k => v if v.internal })[0]
    } if length({ for k, v in services : k => v if v.internal }) > 0
  }

  cluster_external_defaults = {
    for cluster, services in var.cluster_map : cluster => {
      default_service = keys({ for k, v in services : k => v if !v.internal })[0]
    } if length({ for k, v in services : k => v if !v.internal }) > 0
  }

  # Routing Rules
  internal_rules = {
    for cluster, services in var.cluster_map : cluster => {
      for name, config in services : name => {
        actions    = [{ type = "forward", target_group_key = name }]
        conditions = [{ path_pattern = { values = [lookup(config, "path", "/")] } }]
      } if config.internal && lookup(config, "path", null) != null
    }
  }

  external_rules = {
    for cluster, services in var.cluster_map : cluster => {
      for name, config in services : name => {
        actions = [{ type = "forward", target_group_key = name }]
        conditions = concat(
          # Host header condition for subdomain
          config.domain != null ? [{
            host_header = {
              values = [config.domain]
            }
          }] : [],
          # Path pattern condition
          config.path != null ? [{
            path_pattern = {
              values = [config.path]
            }
          }] : []
        )
      } if !config.internal
    }
  }

  #   extra log groups

  extra_log_groups = {
    for entry in flatten([
      for cluster, services in var.cluster_map : [
        for service_name, config in services : [
          for log_group_key, log_group_config in try(config.extra_log_groups, {}) : {
            key = join("/", [service_name, log_group_key])
            value = {
              name              = log_group_config.name
              name_prefix       = log_group_config.name_prefix
              retention_in_days = log_group_config.retention_in_days
              kms_key_id        = log_group_config.kms_key_id
            }
          }
        ]
      ]
    ]) : entry.key => entry.value
  }
}