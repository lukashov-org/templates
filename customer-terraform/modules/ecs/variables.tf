variable "ecs_map" {
  type = map(map(map(object({
    cpu             = number
    memory          = number
    min_tasks       = number
    port            = number
    graviton        = optional(bool, false)
    spot_percentage = optional(number, 0)
    internal        = bool
    image           = string
    command         = optional(list(string), [])
    entrypoint      = optional(list(string), [])
    health_path     = optional(string)
    health_command = optional(object({
      command = list(string)
    }), null)
    path   = optional(string, null)
    domain = optional(string, null)
    secrets = optional(list(object({
      name      = string
      valueFrom = string
    })), [])
    environment = optional(list(object({
      name  = string
      value = string
    })), [])
    permissions = list(object({
      actions   = list(string)
      resources = list(string)
    }))
    extra_log_groups = optional(map(object({
      name              = optional(string, null)
      name_prefix       = optional(string, null)
      retention_in_days = optional(number, 30)
      kms_key_id        = optional(string, null)
    })), {})
  }))))
  description = <<-EOT
  Nested configuration structure for ECS services across environments and clusters.
  Structure:
  - Environment (top-level key): e.g., "prod", "staging"
    - Cluster group (mid-level key): Logical grouping of services e.g., "main", "analytics"
      - Service name (inner key): Unique service identifier e.g., "api-service"
        - Service configuration: {
          cpu             = Fargate CPU units (1024, 2048, etc.)
          memory          = Fargate memory in MB (2048, 4096, etc.)
          min_tasks       = Minimum number of running tasks
          port            = Container port to expose
          graviton        = Whether to use ARM/Graviton2 architecture
          spot_percentage = % of capacity from Fargate Spot (0-100)
          internal        = Whether service is internal-facing
          image           = Container image URI
          health_path     = (Optional) Custom health check path
          path            = (Optional) Application route path for ALB routing
          secret_keys     = List of Secrets Manager secret names to inject
          environment = Key-value pairs of environment variables
          permissions     = IAM policy statements for task execution role
        }
  EOT
}

variable "vpc_map" {
  type = map(object({
    vpc_id                      = string
    public_subnets              = list(string)
    private_subnets             = list(string)
    public_subnets_cidr_blocks  = list(string)
    private_subnets_cidr_blocks = list(string)
  }))
  description = "Map of VPC configurations keyed by environment name. Each entry contains VPC ID, subnet IDs, and CIDR blocks."
}

variable "customer" {
  type        = string
  description = "Customer/organization name used for resource naming and tagging"
}

variable "region" {
  type        = string
  description = "AWS region where resources will be deployed (e.g., 'us-east-1')"
}

variable "certificate_arn" {
  type        = string
  description = "ARN of the ACM certificate for HTTPS listeners. Must be in the same region as the ALB."
}

variable "waf" {
  type        = bool
  default     = false
  description = <<-EOT
  Enable Web Application Firewall protection for ALBs. When true:
  - Creates WAF resources
  - Associates WAF with ALBs
  - Requires AWS WAF v2 setup
  EOT
}

variable "cdn" {
  type        = bool
  default     = false
  description = <<-EOT
  Enable CDN (CloudFront) in front of ALBs. When true:
  - ALB listeners use HTTP instead of HTTPS
  - SSL termination happens at CDN layer
  - Disables HTTPS redirects
  EOT
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Common tags for all resources"
}