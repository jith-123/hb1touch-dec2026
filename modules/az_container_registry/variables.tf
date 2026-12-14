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
  description = "Tags applied to the Container Registry."
  default     = {}
}

variable "acr_config" {
  description = "Container Registry configuration."
  type = object({
    name                          = optional(string, null)
    sku                           = optional(string, "Premium")  # available in Gov
    admin_enabled                 = optional(bool, false)
    public_network_access_enabled = optional(bool, false)
    zone_redundancy_enabled       = optional(bool, false)
    georeplications = optional(list(object({
      location                  = string
      zone_redundancy_enabled   = optional(bool, false)
      regional_endpoint_enabled = optional(bool, false)
    })), [])
  })
  default = {}
}
