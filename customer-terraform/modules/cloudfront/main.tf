locals {
  normalized_names = { for k, v in var.web_map : k => replace(k, ".", "-") }
}

# S3 Bucket for Website Origins
resource "aws_s3_bucket" "website" {
  for_each = { for k, v in var.web_map : k => v if v.website != null }

  bucket = "${var.customer}-${var.region}-${local.normalized_names[each.key]}-${try(each.value.website.bucket_prefix, "website")}"
  tags = {
    Name = "WebsiteOrigin-${local.normalized_names[each.key]}"
  }
}

# CloudFront Origin Access Identity
resource "aws_cloudfront_origin_access_identity" "website" {
  for_each = { for k, v in var.web_map : k => v if v.website != null }
  comment  = "OAI-${local.normalized_names[each.key]}"
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "this" {
  for_each = var.web_map

  enabled             = each.value.enabled
  is_ipv6_enabled     = true
  comment             = "Distribution-${local.normalized_names[each.key]}"
  price_class         = each.value.price_class
  aliases             = each.value.domains
  default_root_object = each.value.default_root_object

  # S3 Origin Configuration
  dynamic "origin" {
    for_each = each.value.website != null ? [1] : []
    content {
      domain_name = aws_s3_bucket.website[each.key].bucket_regional_domain_name
      origin_id   = "S3-${local.normalized_names[each.key]}"
      origin_path = try(each.value.website.path, "/") == "/" ? null : each.value.website.path

      s3_origin_config {
        origin_access_identity = aws_cloudfront_origin_access_identity.website[each.key].cloudfront_access_identity_path
      }
    }
  }

  # ALB Origin Configuration
  dynamic "origin" {
    for_each = each.value.alb != null ? [1] : []
    content {
      domain_name = each.value.alb.dns_name
      origin_id   = "ALB-${local.normalized_names[each.key]}"
      origin_path = try(each.value.alb.path, "/") == "/" ? null : each.value.alb.path

      custom_origin_config {
        http_port              = try(each.value.alb.http_port, 80)
        https_port             = try(each.value.alb.https_port, 443)
        origin_protocol_policy = "https-only"
        origin_ssl_protocols   = ["TLSv1.2", "SSLv3"]
      }
    }
  }

  default_cache_behavior {
    allowed_methods  = each.value.allowed_methods
    cached_methods   = each.value.cached_methods
    target_origin_id = each.value.website != null ? "S3-${local.normalized_names[each.key]}" : "ALB-${local.normalized_names[each.key]}"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = try(each.value.ttl_settings.min, 0)
    default_ttl            = try(each.value.ttl_settings.default, 3600)
    max_ttl                = try(each.value.ttl_settings.max, 86400)
  }

  restrictions {
    geo_restriction {
      restriction_type = try(each.value.geo_restriction.type, "none")
      locations        = try(each.value.geo_restriction.locations, [])
    }
  }

  viewer_certificate {
    acm_certificate_arn      = each.value.acm_certificate_arn
    ssl_support_method       = each.value.ssl_support_method
    minimum_protocol_version = each.value.minimum_protocol_version
  }

  web_acl_id = each.value.waf_enabled ? module.waf[each.key].id : null

  tags = {
    Name = "CloudFront-${local.normalized_names[each.key]}"
  }
}

# S3 Bucket Policy
resource "aws_s3_bucket_policy" "website" {
  for_each = { for k, v in var.web_map : k => v if v.website != null }

  bucket = aws_s3_bucket.website[each.key].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "CloudFrontAccess"
        Effect = "Allow"
        Principal = {
          AWS = aws_cloudfront_origin_access_identity.website[each.key].iam_arn
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.website[each.key].arn}/*"
      },
      {
        Sid       = "EnforceSSL"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.website[each.key].arn,
          "${aws_s3_bucket.website[each.key].arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

# WAF Module
module "waf" {
  source      = "../waf"
  for_each    = var.web_map
  deploy      = each.value.waf_enabled ? true : false
  customer    = var.customer
  name        = replace(each.key, ".", "-")
  scope       = "CLOUDFRONT"
  environment = "global"
}
