variable "cluster_map" {
  description = "Map of RDS cluster configurations"
  type = map(object({
    snapshot_identifier  = optional(string)
    db_name              = optional(string, null)
    engine               = string
    engine_version       = string
    instance_class       = string
    major_engine_version = string
    storage              = number
  }))
}

variable "vpc_map" {
  description = "Map of VPC configurations containing network information"
  type = map(object({
    vpc_id                      = string
    database_subnets            = list(string)
    private_subnets_cidr_blocks = list(string)
  }))
}

variable "customer" {
  description = "Customer/account name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod", "prd", "test"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod, prd, test"
  }
}

variable "vpn_cidr" {
  description = "CIDR block for VPN access to RDS instances"
  type        = string
  validation {
    condition     = can(cidrnetmask(var.vpn_cidr))
    error_message = "Must be a valid CIDR block"
  }
}

variable "default_tags" {
  description = "Default tags to apply to all resources"
  type        = map(string)
  default     = {}
}