variable "resource_group_name"          { type = string }
variable "location"                     { type = string }
variable "project_name"                 { type = string }
variable "environment"                  { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "vnet_integration_subnet_id" {
  type        = string
  description = "Subnet for outbound VNet integration (snet-app). Must have delegation to Microsoft.Web/serverFarms."
}

variable "key_vault_uri" {
  type        = string
  default     = ""
  description = "Base URI of the Key Vault (no trailing slash). Used to build @Microsoft.KeyVault(...) references."
}

variable "app_insights_connection_string" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Application Insights connection string. Injected as APPLICATIONINSIGHTS_CONNECTION_STRING app setting."
}

variable "global_app_env_vars" {
  type        = map(string)
  default     = {}
  description = "Non-secret env vars shared across all web apps (from env/<env>-app.tfvars)."
}

variable "app_service_config" {
  description = "App Service Plan + Web Apps configuration."
  type = object({
    plan_name                     = optional(string, null)
    plan_sku                      = optional(string, "B1")   # B1/B2/B3 dev | P1v3/P2v3 prod
    public_network_access_enabled = optional(bool, true)     # false in UAT/Prod + PE

    web_apps = optional(list(object({
      name              = string
      health_check_path = optional(string, "/health")

      # Container-based deployment (ACR or Docker Hub)
      docker_image_name   = optional(string, null)  # "myapp:latest" — set when using ACR
      docker_registry_url = optional(string, null)  # "https://rpmdevacr.azurecr.io"

      # Code-based deployment (.NET)
      dotnet_version = optional(string, null)  # "8.0" | "9.0" — set when NOT using container

      # Static app settings (non-secret key=value)
      app_settings = optional(map(string), {})

      # KV secret references — each becomes @Microsoft.KeyVault(...) in app settings
      kv_secrets = optional(list(object({
        env_key     = string  # environment variable name the app reads
        secret_name = string  # secret name in Key Vault (must exist)
      })), [])
    })), [])
  })
  default = {}
}
