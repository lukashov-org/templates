variable "cluster_map" {
  type = any
}

variable "vpc_map" {
  type        = any
  description = "VPC configuration map from parent module"
}

variable "customer" {
  type        = string
  description = "Customer/Organization name for resource naming"
}

variable "environment" {
  type        = string
  description = "Deployment environment (e.g., prod, staging)"
}

variable "region" {
  type        = string
  description = "AWS region where resources will be deployed"
}

variable "certificate_arn" {
  type        = string
  description = "ARN of the ACM certificate for HTTPS listeners"
}

variable "waf" {
  type        = bool
  description = "Whether to enable WAF protection for ALBs"
}

variable "cdn" {
  type        = bool
  description = "Whether CDN is enabled in front of the ALBs"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Common tags for all resources"
}
