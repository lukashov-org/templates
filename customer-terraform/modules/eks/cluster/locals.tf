locals {
  access_entries = {
    for record in var.kubectl_access :
    element(split("/", record), length(split("/", record)) - 1) => {
      kubernetes_groups = []
      principal_arn     = record
      policy_associations = {
        system = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            namespaces = []
            type       = "cluster"
          }
        }
      }
    }
  }
}