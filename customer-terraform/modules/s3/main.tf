locals {
  buckets_map = {
    for bucket in flatten([
      for env, buckets in var.buckets_map : [
        for bucket, config in buckets : {
          key         = join("_", [env, bucket])
          env         = env
          name        = bucket
          config      = config
          bucket_name = join("-", compact([var.customer, env, bucket]))
        }
      ]
    ]) : bucket.key => bucket
  }
}

# Bucket Resource
resource "aws_s3_bucket" "this" {
  for_each = local.buckets_map
  bucket   = each.value.bucket_name
  tags     = each.value.config.tags
}

# Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = local.buckets_map
  bucket   = aws_s3_bucket.this[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = each.value.config.kms_key_arn != null ? "aws:kms" : "AES256"
      kms_master_key_id = each.value.config.kms_key_arn
    }
  }
}

# Versioning
resource "aws_s3_bucket_versioning" "this" {
  for_each = local.buckets_map
  bucket   = aws_s3_bucket.this[each.key].id

  versioning_configuration {
    status = each.value.config.versioning ? "Enabled" : "Suspended"
  }
}

# Lifecycle Configuration
resource "aws_s3_bucket_lifecycle_configuration" "lifecycle" {
  for_each = local.buckets_map
  bucket   = aws_s3_bucket.this[each.key].id

  rule {
    id     = "expire-rule"
    status = "Enabled"

    expiration {
      days = each.value.config.expiration_days != null ? each.value.config.expiration_days : 2555
    }

    dynamic "transition" {
      for_each = each.value.config.infrequent_access_days != null ? [each.value.config.infrequent_access_days] : []
      content {
        days          = transition.value
        storage_class = "STANDARD_IA"
      }
    }

    # Transitions (flexible list)
    dynamic "transition" {
      for_each = each.value.config.glacier_days != null ? [each.value.config.glacier_days] : []
      content {
        days          = transition.value
        storage_class = "GLACIER"
      }
    }
  }
}

# Public Access Block
resource "aws_s3_bucket_public_access_block" "public_access" {
  for_each = { for k, v in local.buckets_map : k => v if v.config.block_public_access }
  bucket   = aws_s3_bucket.this[each.key].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Ownership Controls
resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = local.buckets_map
  bucket   = aws_s3_bucket.this[each.key].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Bucket Policies (Cross-Account)
resource "aws_s3_bucket_policy" "this" {
  for_each = {
    for key, value in local.buckets_map :
    key => value
    if length(value.config.cross_account) > 0
  }
  bucket = aws_s3_bucket.this[each.key].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = flatten([
      for account, perms in each.value.config.cross_account : [
        {
          Sid    = "CrossAccountAccess-${account}"
          Effect = "Allow"
          Principal = {
            AWS = "arn:aws:iam::${account}:root"
          }
          Action = perms
          Resource = [
            "${aws_s3_bucket.this[each.key].arn}",
            "${aws_s3_bucket.this[each.key].arn}/*"
          ]
        }
      ]
    ])
  })
}

# Logging (Optional)
resource "aws_s3_bucket_logging" "logging" {
  for_each = { for k, v in local.buckets_map : k => v if v.config.enable_logging }
  bucket   = aws_s3_bucket.this[each.key].id

  target_bucket = each.value.config.logging_bucket
  target_prefix = "logs/${each.value.bucket_name}/"
}