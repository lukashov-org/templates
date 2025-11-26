variable "web_map" {
  description = "Map of CloudFront distributions to create"
  type = map(object({
    # Origin configuration
    website = object({
      path          = optional(string, "/")
      bucket_prefix = optional(string, "static-website")
    })

    alb = optional(object({
      dns_name   = string
      path       = optional(string, "/api")
      http_port  = optional(number, 80)
      https_port = optional(number, 443)
    }))

    # CloudFront settings
    domains             = list(string)
    acm_certificate_arn = string
    default_root_object = optional(string, "index.html")
    enabled             = optional(bool, true)
    waf_enabled         = optional(bool, false)
    price_class         = optional(string, "PriceClass_200")

    # Cache behavior
    allowed_methods = optional(list(string), ["GET", "HEAD", "OPTIONS"])
    cached_methods  = optional(list(string), ["GET", "HEAD", "OPTIONS"])
    ttl_settings = optional(object({
      min     = optional(number, 0)
      default = optional(number, 3600)
      max     = optional(number, 86400)
    }), {})

    # Security
    minimum_protocol_version = optional(string, "TLSv1.2_2021")
    ssl_support_method       = optional(string, "sni-only")

    # Geo-restrictions
    geo_restriction = optional(object({
      type      = optional(string, "none")
      locations = optional(list(string), [])
    }), {})
  }))

  # validation {
  #   condition     = alltrue([for k, v in var.web_map : (v.website != null) != (v.alb != null)])
  #   error_message = "Each distribution must have either website or ALB origin configuration"
  # }
}

variable "customer" {
  type        = string
  description = "Customer/organization name prefix"
}

variable "region" {
  type        = string
  description = "AWS region for resources"
}