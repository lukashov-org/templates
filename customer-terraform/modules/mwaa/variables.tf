variable "mwaa_maps" {
  description = <<-EOD
  Map of Managed Workflow for Apache Airflow (MWAA) environment configurations
  keyed by environment name. Each entry creates a separate MWAA environment.

  Structure:
  - Key: Environment name (e.g., "prod", "staging")
  - Value: Configuration object with the following attributes:

  Required Parameters:
  - customer: Customer/business unit identifier
  - vpc_id: VPC ID for deployment
  - subnet_ids: Private subnets for MWAA components

  Optional Parameters with Defaults:
  - Most parameters have secure defaults following AWS best practices
  - Networking defaults to private-only access
  - Compute defaults to smallest instance class
  - IAM/S3 resources created by default
  EOD

  type = map(object({
    # ======================
    # Required Parameters
    # ======================
    customer = string

    # ======================
    # Core Configuration
    # ======================
    webserver_access_mode = optional(string, "PRIVATE_ONLY")
    environment_class     = optional(string, "mw1.small")
    max_workers           = optional(number, 10)
    min_workers           = optional(number, 1)
    schedulers            = optional(string, null)
    airflow_version       = optional(string, "2.10.3")
    source_cidr           = optional(list(string), [])

    # ======================
    # Security & Encryption
    # ======================
    kms_key_arn           = optional(string, null)
    create_security_group = optional(bool, true)
    security_group_ids    = optional(list(string), [])

    # ======================
    # Logging Configuration
    # ======================
    logging_configuration = optional(object({
      dag_processing_logs = optional(object({
        enabled   = optional(bool, false)
        log_level = optional(string, "INFO")
      }))
      scheduler_logs = optional(object({
        enabled   = optional(bool, false)
        log_level = optional(string, "INFO")
      }))
      task_logs = optional(object({
        enabled   = optional(bool, false)
        log_level = optional(string, "INFO")
      }))
      webserver_logs = optional(object({
        enabled   = optional(bool, false)
        log_level = optional(string, "INFO")
      }))
      worker_logs = optional(object({
        enabled   = optional(bool, false)
        log_level = optional(string, "INFO")
      }))
    }), null)

    # ======================
    # Airflow Configuration
    # ======================
    airflow_configuration_options   = optional(map(string), {})
    weekly_maintenance_window_start = optional(string, "SUN:03:00")

    # ======================
    # IAM Configuration
    # ======================
    create_iam_role               = optional(bool, true)
    iam_role_name                 = optional(string, null)
    additional_principal_arns     = optional(list(string), [])
    iam_role_permissions_boundary = optional(string, null)
    force_detach_policies         = optional(bool, false)
    iam_role_additional_policies  = optional(map(string), {})
    iam_role_path                 = optional(string, "/")
    execution_role_arn            = optional(string, null)

    # ======================
    # S3 Configuration
    # ======================
    dag_s3_path                         = optional(string, "dags/")
    plugins_s3_object_version           = optional(string, null)
    requirements_s3_object_version      = optional(string, null)
    requirements_s3_path                = optional(string, null)
    requirements_s3_file_content_base64 = optional(string, null)
    startup_script_s3_path              = optional(string, null)
    startup_script_file_content_base64  = optional(string, null)
    startup_script_s3_object_version    = optional(string, null)
    plugins_s3_path                     = optional(string, null)
    plugin_s3_file_content_base64       = optional(string, null)
    create_s3_bucket                    = optional(bool, true)
    source_bucket_name                  = optional(string, null)
    source_bucket_prefix                = optional(string, null)
    source_bucket_arn                   = optional(string, null)

    # ======================
    # Tags
    # ======================
    tags = optional(map(string), {})
  }))

  validation {
    condition     = alltrue([for k, v in var.mwaa_maps : contains(["PUBLIC_ONLY", "PRIVATE_ONLY"], v.webserver_access_mode)])
    error_message = "webserver_access_mode must be either 'PUBLIC_ONLY' or 'PRIVATE_ONLY'"
  }
}

variable "vpc_map" {
  type = map(object({
    vpc_id          = string
    private_subnets = list(string)
  }))
  description = "Map of VPC configurations keyed by environment name. Each entry contains VPC ID, subnet IDs, and CIDR blocks."
}

variable "vpn_vpc_cidr" {
  type        = string
  description = "CIDR block of the VPN VPC, used for source CIDR in MWAA environments."
  default     = null
}