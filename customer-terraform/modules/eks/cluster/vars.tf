variable "cluster_map" {
  type = any
}

variable "vpc_map" {
  type = any
}

variable "pod_identities" {
  type = any
}

variable "environment" {
  type = string
}

variable "customer" {
  type = string
}

variable "kubectl_access" {
  type = list(string)
}

variable "region" {
  type = string
}

variable "role_arn" {
  type = string
}
