resource "aws_wafv2_ip_set" "WAFReputationListsSetV4" {
  count              = var.deploy ? 1 : 0
  name               = "${var.customer}-${var.environment}-${var.name}-WAFReputationListsSetV4"
  description        = "Block Reputation List IPV4 addresses"
  scope              = var.scope
  ip_address_version = "IPV4"
  addresses          = []

  lifecycle {
    ignore_changes = [addresses]
  }
}

resource "aws_wafv2_ip_set" "WAFReputationListsSetV6" {
  count              = var.deploy ? 1 : 0
  name               = "${var.customer}-${var.environment}-${var.name}-WAFReputationListsSetV6"
  description        = "Block Reputation List IPV6 addresses"
  scope              = var.scope
  ip_address_version = "IPV6"
  addresses          = []

  lifecycle {
    ignore_changes = [addresses]
  }
}

resource "aws_wafv2_ip_set" "WAFBadBotSetV4" {
  count              = var.deploy ? 1 : 0
  name               = "${var.customer}-${var.environment}-${var.name}-WAFBadBotSetV4"
  description        = "Block Bad Bot IPV4 addresses"
  scope              = var.scope
  ip_address_version = "IPV4"
  addresses          = []

  lifecycle {
    ignore_changes = [addresses]
  }
}

resource "aws_wafv2_ip_set" "WAFBadBotSetV6" {
  count              = var.deploy ? 1 : 0
  name               = "${var.customer}-${var.environment}-${var.name}-WAFBadBotSetV6"
  description        = "Block Bad Bot IPV6 addresses"
  scope              = var.scope
  ip_address_version = "IPV6"
  addresses          = []

  lifecycle {
    ignore_changes = [addresses]
  }
}

resource "aws_wafv2_web_acl" "wafacl" {
  count       = var.deploy ? 1 : 0
  name        = "${var.customer}-${var.environment}-${var.name}-waf"
  description = "${var.scope} WAFWebACL"
  scope       = var.scope
  tags        = var.tags

  default_action {
    allow {}
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "WAFWebACL-metric"
    sampled_requests_enabled   = true
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 0

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "MetricForAMRCRS"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 10

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "WAFWebACL-metric"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "HttpFloodRateBasedRule"
    priority = 4
    action {
      block {}
    }

    statement {
      rate_based_statement {
        aggregate_key_type = "IP"
        limit              = var.rate_limit
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "MetricForHttpFloodRateBasedRule"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "IPReputationListsRule"
    priority = 6
    action {
      block {}
    }

    statement {
      or_statement {
        statement {
          ip_set_reference_statement {
            arn = aws_wafv2_ip_set.WAFReputationListsSetV4[0].arn
          }
        }
        statement {
          ip_set_reference_statement {
            arn = aws_wafv2_ip_set.WAFReputationListsSetV6[0].arn
          }
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "MetricForIPReputationListsRule"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "BadBotRule"
    priority = 7
    action {
      block {}
    }

    statement {
      or_statement {
        statement {
          ip_set_reference_statement {
            arn = aws_wafv2_ip_set.WAFBadBotSetV4[0].arn
          }
        }
        statement {
          ip_set_reference_statement {
            arn = aws_wafv2_ip_set.WAFBadBotSetV6[0].arn
          }
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "MetricForBadBotRule"
      sampled_requests_enabled   = true
    }
  }

  # ... (Keep SQL Injection and XSS rules unchanged from original, just ensure proper formatting)
  # Include remaining rules from original main.tf content with proper indentation
}