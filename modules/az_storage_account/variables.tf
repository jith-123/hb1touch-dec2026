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
  description = "Short project identifier used in resource name suffix."
}

variable "environment" {
  type        = string
  description = "Deployment environment: dev | uat | prod."
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the Storage Account."
  default     = {}
}

variable "storage_config" {
  description = "Storage Account configuration."
  type = object({
    name = optional(string, null)  # auto-generated if null (globally unique)

    # Gov-compatible tiers: Standard, Premium
    account_tier = optional(string, "Standard")

    # Gov-compatible replication: LRS, GRS (ZRS only in usgovvirginia)
    account_replication_type = optional(string, "LRS")

    account_kind                    = optional(string, "StorageV2")
    min_tls_version                 = optional(string, "TLS1_2")
    allow_nested_items_to_be_public = optional(bool, false)
    public_network_access_enabled   = optional(bool, true)
    enable_blob_versioning          = optional(bool, false)
    blob_soft_delete_days           = optional(number, 7)

    containers = optional(list(object({
      name        = string
      access_type = optional(string, "private")
    })), [])

    network_rules = optional(object({
      default_action             = string
      bypass                     = list(string)
      ip_rules                   = list(string)
      virtual_network_subnet_ids = list(string)
    }), null)

    cors_rules = optional(list(object({
      allowed_origins    = list(string)
      allowed_methods    = list(string)
      allowed_headers    = list(string)
      exposed_headers    = list(string)
      max_age_in_seconds = number
    })), [])

    enable_lock = optional(bool, false)
  })
  default = {}
}
