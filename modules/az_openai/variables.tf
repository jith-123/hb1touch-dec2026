variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "location" {
  type        = string
  description = "Azure region. Gov: usgovvirginia (only Gov region with OpenAI)."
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
  description = "Tags applied to all resources in this module."
  default     = {}
}

variable "openai_config" {
  description = "Azure OpenAI Service configuration."
  type = object({
    name                  = optional(string, null)
    custom_subdomain_name = optional(string, null)  # auto-set from project/env if null

    # S0 is the only SKU available in both Public and Azure Government
    sku_name = optional(string, "S0")

    public_network_access_enabled      = optional(bool, true)
    outbound_network_access_restricted = optional(bool, false)

    network_acls = optional(object({
      default_action = string  # "Allow" | "Deny"
      ip_rules       = optional(list(string), [])
      virtual_network_rules = optional(list(object({
        subnet_id = string
      })), [])
    }), null)

    # Model deployments — one entry per model to deploy
    # Gov model availability: verify at
    # https://learn.microsoft.com/azure/ai-services/openai/concepts/models
    deployments = optional(list(object({
      name          = string
      model_name    = string  # e.g. "gpt-4o", "gpt-4o-mini", "text-embedding-ada-002"
      model_version = string  # e.g. "2024-11-20"
      sku_name      = optional(string, "GlobalStandard")  # "Standard" | "GlobalStandard"
      capacity      = optional(number, 10)                # TPM in thousands
    })), [])
  })
  default = {}
}
