variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "project_name" {
  type        = string
  description = "Short project identifier used in resource names."
}

variable "environment" {
  type        = string
  description = "Deployment environment: dev | uat | prod."
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to all NSG resources."
  default     = {}
}


variable "nsg_config" {
  description = "NSG configuration — one entry per NSG to create."
  type = object({
    nsgs = list(object({
      name = string
      subnet_name = optional(string, null)
      rules = optional(list(object({
        name      = string
        priority  = number
        direction = string  # "Inbound" | "Outbound"
        access    = string  # "Allow" | "Deny"
        protocol  = string  # "Tcp" | "Udp" | "Icmp" | "Esp" | "Ah" | "*"

        source_port_range  = optional(string, "*")
        source_port_ranges = optional(list(string), null)

        destination_port_range  = optional(string, null)
        destination_port_ranges = optional(list(string), null)

        source_address_prefix   = optional(string, null)
        source_address_prefixes = optional(list(string), null)

        destination_address_prefix   = optional(string, null)
        destination_address_prefixes = optional(list(string), null)
      })), [])
    }))
  })
}
