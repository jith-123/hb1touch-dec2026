variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "location" {
  type        = string
  description = "Azure region. Gov: usgovvirginia."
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
  description = "Tags applied to the AI Search service."
  default     = {}
}

variable "ai_search_config" {
  description = "Azure AI Search configuration."
  type = object({
    name = optional(string, null)

    # Gov-available SKUs: basic | standard | standard2 | standard3
    # Note: "free" is NOT available in Azure Government
    sku = optional(string, "standard")

    replica_count   = optional(number, 1)   # >= 2 for SLA; >= 3 for HA
    partition_count = optional(number, 1)   # 1 | 2 | 3 | 4 | 6 | 12

    public_network_access_enabled = optional(bool, true)
    local_authentication_enabled  = optional(bool, false)  # use Entra ID
  })
  default = {}
}
