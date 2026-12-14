variable "resource_group_name"  { type = string }
variable "location"             { type = string }
variable "project_name"         { type = string }
variable "environment"          { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "storage_account_id" {
  type        = string
  description = "Resource ID of the storage account. Used to create per-app deployment blob containers."
}

variable "storage_account_blob_endpoint" {
  type        = string
  description = "Primary blob endpoint (e.g. https://<name>.blob.core.windows.net/). Used to build storage_container_endpoint."
}

variable "vnet_integration_subnet_id" {
  type        = string
  description = "Subnet for VNet integration (snet-func-flex). Must have delegation: Microsoft.App/environments."
}

variable "application_insights_connection_string" {
  type      = string
  sensitive = true
  default   = ""
}

variable "key_vault_uri" {
  type        = string
  default     = ""
  description = "Base URI of the Key Vault for @Microsoft.KeyVault(...) secret references."
}

variable "global_app_env_vars" {
  type        = map(string)
  default     = {}
  description = "Non-secret env vars shared across all apps (from dev-app.tfvars). Merged into every flex function app's app_settings. App-level app_settings take precedence on key collision."
}

variable "function_config" {
  description = "Flex Consumption (FC1) function app configuration."
  type = object({
    public_network_access_enabled = optional(bool, true)
    maximum_instance_count        = optional(number, 10)
    instance_memory_mb            = optional(number, 2048)

    function_apps = optional(list(object({
      name            = string
      runtime_version = optional(string, "3.11")
      app_settings   = optional(map(string), {})
      kv_secrets = optional(list(object({
        env_key     = string
        secret_name = string
      })), [])
    })), [])
  })
  default = {}
}
