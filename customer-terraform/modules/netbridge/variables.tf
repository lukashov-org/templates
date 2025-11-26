variable "netbridge_map" {
  type = map(object({
    transit_gateways = optional(map(string))
    vpc_peerings     = optional(map(string))
  }))
  default = {}
}

variable "vpc_map" {
  type = any
}
