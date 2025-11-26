variable "vpc_module_version" {
  type        = string
  description = "The version of the VPC module to use."
  // Specifies the version of the VPC module. This ensures compatibility and consistency across deployments.
}

variable "region" {
  type        = string
  description = "The AWS region to deploy resources in."
  // Defines the AWS region where the VPC and associated resources will be created.
}

variable "customer" {
  type    = string
  default = "customer"
}

variable "account_id" {
  type    = number
  default = 248189927682
}

variable "vpc_number_of_azd" {
  type        = number
  default     = 2
  description = "The number of availability zones to use for the VPC."
  // Determines the number of availability zones to distribute resources across for high availability.
}

variable "vpc_map" {
  type = map(object({
    cidr_index          = number
    region              = optional(string)
    customer            = string
    public_subnets      = bool
    private_subnets     = bool
    database_subnets    = bool
    elasticache_subnets = bool
    intra_subnets       = bool
  }))
  default     = {}
  description = "A map of VPC configurations. Each key is a unique identifier for the VPC, and the value is an object containing the configuration details."
  // Provides a flexible way to define multiple VPCs with their respective configurations, such as CIDR blocks and subnet types.
}

variable "enable_s3_endpoint" {
  type        = bool
  default     = true
  description = "Whether to create S3 Gateway endpoints for all VPCs"
  // Enables or disables the creation of S3 Gateway endpoints for the VPCs.
}

variable "s3_endpoint_policy" {
  type        = string
  default     = <<-EOT
    {
      "Version": "2008-10-17",
      "Statement": [
        {
          "Effect": "Allow",
          "Principal": "*",
          "Action": "*",
          "Resource": "*"
        }
      ]
    }
  EOT
  description = "Policy document for the S3 endpoint"
  // Defines the IAM policy for the S3 endpoint, controlling access to S3 resources.
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Common tags for all endpoints"
  // Specifies common tags to be applied to all resources for better organization and cost tracking.
}

