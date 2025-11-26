## VPC
#
# module "vpc" {
#   source                  = "../../modules/vpc"
#   vpc_map = {
#     prod = {
#       cidr_index          = 100,
#       region              = var.region,
#       customer            = var.customer
#       public_subnets      = true,
#       private_subnets     = true,
#       database_subnets    = false,
#       elasticache_subnets = false,
#       intra_subnets       = false
#     }
#   }
# }
# 
# ## Netbridge
# 
# module "netbridge" {
#   source        = "../../modules/netbridge"
#   vpc_map       = module.vpc.outputs
#   netbridge_map = {
#     prod = {
#       transit_gateways = {
#         # "1.1.1.1/32" = "tgw-0b7c6aaeababc82d9"
#       }
#       vpc_peerings = {
#         "172.31.0.0/16" = "pcx-009366a6209a36d00"
#       }
#     }
#   }
#   depends_on = [module.vpc]
# }
# 
# ## EKS
# 
# module "eks_clusters" {
#   source                  = "../../modules/eks"
#   customer                = var.customer
#   region                  = var.region
#   role_arn                = "arn:aws:iam::${var.account_id}:role/${var.customer}-devops-terraform"
#   vpc_map                 = module.vpc.outputs
#   kubectl_access          = [
#     "arn:aws:iam::248189927682:role/aws-reserved/sso.amazonaws.com/eu-west-1/AWSReservedSSO_AWSAdministratorAccess_abfe5ac6870cb53f"
#   ]
#   eks_map                 = {
#     prod = {          
#       main                = {
#         cluster_version   = "1.31"
#         eks_public_access = true
#         argocd            = true
#         app_of_apps_path  = "prod/app-of-apps"
#       }
#     }
#   }
#   pod_identities = {
#     external-secrets = {  
#       namespace = "external-secrets"  
#       statement = [
#         {
#           Action = [
#               "secretsmanager:GetSecretValue",
#               "kms:Decrypt"
#           ]
#           Effect   = "Allow"
#           Resource = "*"
#         }
#       ]
#     }
#     keda-operator = {  
#       namespace = "keda-operator"  
#       statement = [
#         {
#           Action = [
#               "cloudwatch:*"
#           ]
#           Effect   = "Allow"
#           Resource = "*"
#         }
#       ]
#     }
#   }
# }
# 
# 
# ## ECS
# 
# module "ecs_clusters" {
#   source        = "../../modules/ecs"
#   customer      = var.customer
#   region        = var.region
#   certificate_arn = "arn:aws:acm:eu-west-1:248189927682:certificate/1d582045-d500-4911-92b3-f30e07ab6e54"
#   vpc_map       = module.vpc.outputs
#   waf           = false
#   ecs_map       = {
#     prod = {
#       main = {
#         service1 = {
#           internal = false
#           #path = "/api1" # null if not needed
#           path = null
#           image = "248189927682.dkr.ecr.eu-west-1.amazonaws.com/test:latest"
#           port = 5001
#           cpu = 256
#           memory = 512
#           min_tasks = 6
#           spot_percentage = 50
#           graviton = true
#           secret_keys = [] # ["key1", "key2"]
#           permissions = [
#             {
#               actions   = ["s3:List*"]
#               resources = ["arn:aws:s3:::*"]
#             }
#           ]
#         }
#         service3 = {
#           internal = false
#           path = "/api/auth" # null if not needed
#           image = "248189927682.dkr.ecr.eu-west-1.amazonaws.com/test:latest"
#           port = 5001
#           cpu = 256
#           memory = 512
#           min_tasks = 1
#           spot_percentage = 50
#           graviton = true
#           secret_keys = [] # ["key1", "key2"]
#           permissions = [
#             {
#               actions   = ["s3:List*"]
#               resources = ["arn:aws:s3:::*"]
#             }
#           ]
#         }
#         service2 = {
#           internal = true
#           path = "/test2" # null if not needed
#           image = "248189927682.dkr.ecr.eu-west-1.amazonaws.com/test:latest"
#           port = 5001
#           cpu = 512
#           memory = 1024
#           min_tasks = 2
#           spot_percentage = 100
#           graviton = true
#           secret_keys = [] # ["key1", "key2"]
#           permissions = [
#             {
#               actions   = ["s3:List*"]
#               resources = ["arn:aws:s3:::*"]
#             }
#           ]
#         }
#       }
#     }
#   }
# }
# 
# ## RDS
# 
# module "rds" {
#   source                  = "../../modules/rds"
#   vpc_map = module.vpc.outputs
#   customer = var.customer
#   vpn_cidr = "10.250.0.0/22"
#   rds_map = {
#     prod = {
#       #mysql = {
#       #  snapshot_identifier = "arn:aws:rds:eu-west-1:248189927682:snapshot:final-customer-dev-mysql-rds-c8c81b44"
#       #  engine = "mysql"
#       #  engine_version = "8.0"
#       #  instance_class = "db.r5d.large"
#       #  major_engine_version = "8.0"
#       #  storage = 30
#       #}
#       psql = {
#         snapshot_identifier = null
#         engine = "postgres"
#         engine_version = "17.4"
#         instance_class = "db.r5d.large"
#         major_engine_version = "17"
#         storage = 50
#       }
#       new-psql = {
#         snapshot_identifier = null
#         engine = "postgres"
#         engine_version = "17.4"
#         instance_class = "db.r5d.large"
#         major_engine_version = "17"
#         storage = 50
#       }
#     }
#   }
# }
# 
# ## Aurora
#
# module "aurora" {
#   source = "../../modules/aurora"
#   vpc_map = module.vpc.outputs
#   customer = var.customer
#   vpn_cidr = "10.250.0.0/22"
#   aurora_map = {
#     prod = {
#       psql = {
#         snapshot_identifier = null
#         engine = "aurora-postgresql"
#         engine_version = "16"
#         instance_class = "db.r5.large"
#       }
#       #mysql = {
#       #  snapshot_identifier = "arn:aws:rds:eu-west-1:248189927682:snapshot:final-customer-dev-mysql-rds-c8c81b44"
#       #  engine = "aurora-mysql"
#       #  engine_version = "8.0"
#       #  instance_class = "db.r5.large"
#       #}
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
