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

variable "tenant_id" {
  type        = string
  description = "Azure AD Tenant ID."
  sensitive   = true
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the Key Vault."
  default     = {}
}

variable "key_vault_config" {
  description = "Key Vault configuration."
  type = object({
    name                          = optional(string, null)
    sku_name                      = optional(string, "standard")  # "standard" available in Gov
    enable_rbac_authorization     = optional(bool, true)
    purge_protection_enabled      = optional(bool, false)
    soft_delete_retention_days    = optional(number, 7)
    public_network_access_enabled = optional(bool, true)
    network_acls = optional(object({
      default_action             = string         # "Allow" | "Deny"
      bypass                     = string          # "AzureServices" | "None"
      ip_rules                   = list(string)
      virtual_network_subnet_ids = list(string)
    }), null)
  })
  default = {}
}
