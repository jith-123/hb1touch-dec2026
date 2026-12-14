###############################################################################
# az_vnet — Input Variables
###############################################################################

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group to deploy into."
}

variable "location" {
  type        = string
  description = "Azure region. Public: eastus/eastus2. Gov: usgovvirginia/usgovtexas."
}

variable "project_name" {
  type        = string
  description = "Short project identifier — used in auto-generated resource names."
}

variable "environment" {
  type        = string
  description = "Deployment environment."
  validation {
    condition     = contains(["dev", "uat", "prod", "demo"], var.environment)
    error_message = "environment must be one of: dev, uat, prod, demo."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to all resources in this module."
  default     = {}
}

variable "vnet_config" {
  description = "Virtual Network and subnet configuration."
  type = object({
    # Optional explicit name; defaults to <project>-<env>-vnet
    name          = optional(string, null)
    address_space = list(string)
    dns_servers   = optional(list(string), [])

    # Optional DDoS Standard protection plan attachment
    ddos_protection_plan = optional(object({
      id     = string
      enable = bool
    }), null)

    subnets = list(object({
      name             = string
      address_prefixes = list(string)

      # Azure service endpoints (e.g. "Microsoft.KeyVault", "Microsoft.Storage")
      service_endpoints = optional(list(string), [])

      # Private endpoint / private link network policies (azurerm 4.x string attribute)
      # Values: "Disabled" | "Enabled" | "NetworkSecurityGroupEnabled" | "RouteTableEnabled"
      private_endpoint_network_policies             = optional(string, "Disabled")
      private_link_service_network_policies_enabled = optional(bool, false)

      # Associate a pre-existing NSG to this subnet (pass the resource ID)
      nsg_id = optional(string, null)

      # Associate a pre-existing Route Table to this subnet (pass the resource ID)
      route_table_id = optional(string, null)

      # Zero or more subnet delegations (e.g. for App Service, AKS, ML)
      delegations = optional(list(object({
        name         = string
        service_name = string           # e.g. "Microsoft.Web/serverFarms"
        actions      = optional(list(string), [])
      })), [])
    }))
  })
}
