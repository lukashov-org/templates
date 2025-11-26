output "id" {
  description = "ARN of the WAF Web ACL"
  value       = var.deploy ? aws_wafv2_web_acl.wafacl[0].arn : null
}

output "ip_set_arns" {
  description = "Map of IP set ARNs"
  value = var.deploy ? {
    reputation_v4 = aws_wafv2_ip_set.WAFReputationListsSetV4[0].arn
    reputation_v6 = aws_wafv2_ip_set.WAFReputationListsSetV6[0].arn
    badbot_v4     = aws_wafv2_ip_set.WAFBadBotSetV4[0].arn
    badbot_v6     = aws_wafv2_ip_set.WAFBadBotSetV6[0].arn
  } : null
}