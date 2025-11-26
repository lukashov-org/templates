variable "buckets_map" {
  description = <<-EOT
  A nested map defining buckets per environment. Structure:
  {
    "<env>" = {
      "<bucket_name>" = {
        versioning             = (optional) bool
        expiration_days        = (optional) number
        glacier_days           = (optional) number
        infrequent_access_days = (optional) number
        cross_account          = (optional) map of account IDs to list of permissions
        tags                   = (optional) map of tags
        kms_key_arn            = (optional) KMS ARN for encryption
        block_public_access    = (optional) bool (default: true)
        enable_logging         = (optional) bool
        logging_bucket         = (optional) target bucket name
      }
    }
  }
  EOT

  type = map(
    map(
      object({
        versioning             = optional(bool, false)
        expiration_days        = optional(number)
        glacier_days           = optional(number)
        infrequent_access_days = optional(number)
        cross_account          = optional(map(list(string)), {})
        tags                   = optional(map(string), {})
        kms_key_arn            = optional(string)
        block_public_access    = optional(bool, true)
        enable_logging         = optional(bool, false)
        logging_bucket         = optional(string)
      })
    )
  )
}




variable "customer" {
  type        = string
  description = "Customer name prefix for buckets"
}