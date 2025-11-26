# ---------------------------------------------------------------------------------------------------------------------
# MWAA S3 Bucket
# ---------------------------------------------------------------------------------------------------------------------
#tfsec:ignore:AWS017 tfsec:ignore:AWS002 tfsec:ignore:AWS077
resource "aws_s3_bucket" "mwaa" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.create_s3_bucket
  }


  bucket = each.value.source_bucket_name != null ? format("%s-%s-%s", each.value.customer, each.key, each.value.source_bucket_name) : null

  tags = merge(
    each.value.tags,
    {
      mwaa_environment = format("%s-%s", each.value.customer, each.key)
    }
  )
}

#tfsec:ignore:aws-s3-encryption-customer-key
resource "aws_s3_bucket_server_side_encryption_configuration" "mwaa" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.create_s3_bucket
  }

  bucket = aws_s3_bucket.mwaa[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "mwaa" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.create_s3_bucket
  }

  bucket = aws_s3_bucket.mwaa[each.key].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "mwaa" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.create_s3_bucket
  }

  bucket = aws_s3_bucket.mwaa[each.key].id


  block_public_acls       = true
  block_public_policy     = true
  restrict_public_buckets = true
  ignore_public_acls      = true
}
resource "aws_s3_object" "requirements_file" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.requirements_s3_path != null && value.requirements_s3_file_content_base64 != null
  }
  bucket         = aws_s3_bucket.mwaa[each.key].id
  key            = each.value.requirements_s3_path
  content_base64 = each.value.requirements_s3_file_content_base64

  depends_on = [aws_s3_bucket_versioning.mwaa]
}

resource "aws_s3_object" "plugin_file" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.plugins_s3_path != null && value.plugin_s3_file_content_base64 != null
  }
  bucket         = aws_s3_bucket.mwaa[each.key].id
  key            = each.value.plugins_s3_path
  content_base64 = each.value.plugin_s3_file_content_base64

  depends_on = [aws_s3_bucket_versioning.mwaa]
}

resource "aws_s3_object" "startup_script" {
  for_each = {
    for key, value in var.mwaa_maps :
    key => value if value.startup_script_s3_path != null && value.startup_script_file_content_base64 != null
  }
  bucket         = aws_s3_bucket.mwaa[each.key].id
  key            = each.value.startup_script_s3_path
  content_base64 = each.value.startup_script_file_content_base64

  depends_on = [aws_s3_bucket_versioning.mwaa]
}

# ---------------------------------------------------------------------------------------------------------------------
module "mwaa" {
  for_each = var.mwaa_maps
  source   = "aws-ia/mwaa/aws"
  version  = "0.0.6"

  # Core configuration
  name                            = format("%s-%s-mwaa", each.value.customer, each.key)
  vpc_id                          = var.vpc_map[each.key].vpc_id
  private_subnet_ids              = var.vpc_map[each.key].private_subnets
  webserver_access_mode           = each.value.webserver_access_mode
  environment_class               = each.value.environment_class
  max_workers                     = each.value.max_workers
  min_workers                     = each.value.min_workers
  schedulers                      = each.value.schedulers
  airflow_version                 = each.value.airflow_version
  source_cidr                     = compact(flatten([each.value.source_cidr, var.vpn_vpc_cidr]))
  kms_key                         = each.value.kms_key_arn
  weekly_maintenance_window_start = each.value.weekly_maintenance_window_start
  airflow_configuration_options = merge(
    each.value.airflow_configuration_options,
    local.airflow_defaults_configuration_options,
    {
      "webserver.instance_name" = "${title(each.value.customer)} Airflow ${title(each.key)} DAGs"
    }
  )

  # IAM configuration
  create_iam_role               = each.value.create_iam_role
  iam_role_name                 = each.value.iam_role_name
  additional_principal_arns     = each.value.additional_principal_arns
  iam_role_permissions_boundary = each.value.iam_role_permissions_boundary
  force_detach_policies         = each.value.force_detach_policies
  iam_role_additional_policies  = each.value.iam_role_additional_policies
  iam_role_path                 = each.value.iam_role_path
  execution_role_arn            = each.value.execution_role_arn

  # S3 configuration
  dag_s3_path                      = each.value.dag_s3_path
  requirements_s3_path             = each.value.requirements_s3_path
  requirements_s3_object_version   = try(aws_s3_object.requirements_file[each.key].version_id, each.value.requirements_s3_object_version)
  startup_script_s3_path           = each.value.startup_script_s3_path
  startup_script_s3_object_version = try(aws_s3_object.startup_script[each.key].version_id, each.value.requirements_s3_object_version)
  plugins_s3_path                  = each.value.plugins_s3_path
  plugins_s3_object_version        = try(aws_s3_object.plugin_file[each.key].version_id, each.value.plugins_s3_object_version)
  create_s3_bucket                 = false
  source_bucket_name               = null
  use_source_bucket_name_as_prefix = false
  source_bucket_arn                = each.value.source_bucket_arn == null ? aws_s3_bucket.mwaa[each.key].arn : each.value.source_bucket_arn

  # Security configuration
  create_security_group = each.value.create_security_group
  security_group_ids    = each.value.security_group_ids

  # Logging configuration
  logging_configuration = each.value.logging_configuration

  # Tags
  tags = merge(
    each.value.tags,
    {
      mwaa_environment = format("%s-%s", each.value.customer, each.key)
    }
  )
}