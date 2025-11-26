variable "organization" {
  type = string
}

variable "repos" {
  type = list(string)
}

variable "github" {
  type    = bool
  default = false
}

variable "ecr_repositories" {
  type = list(string)
}

variable "accounts" {
  type = list(number)
}
