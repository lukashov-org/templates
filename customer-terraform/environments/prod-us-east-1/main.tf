# module "cloudfront" {
#   source = "../../modules/cloudfront"
#   customer = var.customer
#   region = var.region
#   web_map = {
#     main = {
#       domains = ["web.evgenyl.com", "api.evgenyl.com"]
#       acm_certificate_arn = "arn:aws:acm:us-east-1:248189927682:certificate/9328fb66-53ab-486e-a2ec-b2f48f251b70"
#       waf = true
#       website = true
#       website_path = "/"
#       alb = true
#       alb_path = "/api"
#       alb_dns = "example.applicationloadbalancer.com"
#     }
#   }
# }
#
# module "s3buckets" {
#   source = "../../modules/s3"
#   customer = var.customer
#   buckets_map = {
#     prod = {
#       bucket-name777 = {
#         versioning = false
#         infrequent_access_days = 200
#         glacier_days = 365
#         expiration_days = null
#         cross_account = {
#           "794038248851" = ["s3:Get*", "s3:List*"],
#           "084828564761" = ["s3:Put*", "s3:Delete*"]
#         }
#       }
#       bucket-name666 = {
#         versioning = false
#         infrequent_access_days = null
#         glacier_days = null
#         expiration_days = null
#         cross_account = {}
#       }
#     }
#   }
# }
# 


