variable "resource_group_name"        { type = string }
variable "location"                   { type = string }
variable "project_name"               { type = string }
variable "environment"                { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}
variable "log_analytics_workspace_id" { type = string }
variable "infrastructure_subnet_id" {
  type        = string
  description = "Subnet ID for Container Apps infra (snet-app or dedicated)."
}

# Key Vault URI — used to build KV reference secrets for Container Apps.
# Format: "https://<kv-name>.vault.azure.net" (no trailing slash)
# Gov format: "https://<kv-name>.vault.usgovcloudapi.net"
variable "key_vault_uri" {
  type        = string
  default     = ""
  description = "Base URI of the Key Vault. Set from module.key_vault[0].key_vault_uri in main.tf."
}

# Non-secret env vars from env/<env>-app.tfvars — added to every container app's env block.
# Per-app env_vars in aca_config take precedence over these globals.
variable "global_app_env_vars" {
  type        = map(string)
  default     = {}
  description = "Non-secret key=value settings shared across all container apps (from env/<env>-app.tfvars)."
}

variable "aca_config" {
  description = "Container Apps Environment + Apps configuration."
  type = object({
    environment_name               = optional(string, null)
    internal_load_balancer_enabled = optional(bool, true)  # true = private, no public IP

    workload_profiles = optional(list(object({
      name          = string
      type          = optional(string, "Consumption")  # "Consumption" | "D4" | "D8"
      minimum_count = optional(number, 0)
      maximum_count = optional(number, 10)
    })), [{ name = "Consumption", type = "Consumption", minimum_count = 0, maximum_count = 10 }])

    apps = optional(list(object({
      name          = string
      image         = string           # e.g. "myacr.azurecr.io/myapp:latest"
      revision_mode = optional(string, "Single")
      min_replicas  = optional(number, 1)
      max_replicas  = optional(number, 5)
      cpu           = optional(number, 0.5)
      memory        = optional(string, "1Gi")
      env_vars = optional(list(object({
        name        = string
        value       = optional(string, null)
        secret_name = optional(string, null)  # reference to a Container App secret
      })), [])
      # KV secret references — each entry creates a Container App secret backed by KV
      # and injects an env var pointing to that secret.
      # Example tfvars entry:
      #   kv_secrets = [
      #     { env_key = "OpenAI__ApiKey",    secret_name = "openai-api-key" },
      #     { env_key = "Cosmos__ConnStr",   secret_name = "cosmos-connstring" }
      #   ]
      kv_secrets = optional(list(object({
        env_key     = string  # environment variable name the app reads
        secret_name = string  # secret name in Key Vault (must exist in KV)
      })), [])
      ingress = optional(object({
        external_enabled = optional(bool, false)  # false = internal only
        target_port      = number
        transport        = optional(string, "http")
      }), null)
    })), [])
  })
  default = {}
}
