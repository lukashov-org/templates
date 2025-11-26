variable "customer" {
  type        = string
  description = "Customer/owner name for resource naming"
}

variable "name" {
  type        = string
  description = "Base name for resources"
}

variable "scope" {
  type        = string
  description = "Scope of WAF (REGIONAL or CLOUDFRONT)"
  validation {
    condition     = contains(["REGIONAL", "CLOUDFRONT"], var.scope)
    error_message = "Scope must be either REGIONAL or CLOUDFRONT."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment (e.g., dev, prod)"
}

variable "deploy" {
  type        = bool
  description = "Whether to create WAF resources"
}

variable "rate_limit" {
  type        = number
  default     = 300
  description = "Request rate limit for flood protection"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags to apply to all resources"
}