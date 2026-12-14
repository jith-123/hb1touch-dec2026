###############################################################################
# Root Variables
###############################################################################

# ── Cloud / Subscription ──────────────────────────────────────────────────────

variable "subscription_id" {
  type        = string
  description = "Azure Subscription ID."
  sensitive   = true
}

variable "tenant_id" {
  type        = string
  description = "Azure Active Directory Tenant ID."
  sensitive   = true
}

variable "azure_environment" {
  type        = string
  description = <<-EOT
    Azure cloud environment.
      "public"       → Azure Commercial  (used until Gov subscription is issued)
      "usgovernment" → Azure US Government
    All SKUs in this project are validated for both — no changes needed to
    switch except this variable and the location variable.
  EOT
  default = "public"
  validation {
    condition     = contains(["public", "usgovernment"], var.azure_environment)
    error_message = "azure_environment must be 'public' or 'usgovernment'."
  }
}

# ── Project / Environment ─────────────────────────────────────────────────────

variable "project_name" {
  type        = string
  description = "Short project identifier used in all resource names (lowercase, 2-12 chars, no spaces)."
  validation {
    condition     = can(regex("^[a-z0-9-]{2,12}$", var.project_name))
    error_message = "project_name must be 2–12 lowercase alphanumeric characters or hyphens."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment."
  validation {
    condition     = contains(["dev", "uat", "prod", "demo"], var.environment)
    error_message = "environment must be one of: dev, uat, prod, demo."
  }
}

variable "location" {
  type        = string
  description = <<-EOT
    Primary Azure region for all resources.
    Public cloud  : eastus | eastus2 | westus2 | centralus
    US Government : usgovvirginia | usgovtexas | usgovariz
    All resource types and SKUs used in this project are available in both
    usgovvirginia and usgovtexas.
  EOT
}

variable "resource_group_name" {
  type        = string
  description = <<-EOT
    Resource group name.
    - When features.enable_resource_group = true  → used as the RG name to create
      (auto-generated as <project>-<env>-rg if left null).
    - When features.enable_resource_group = false → bring-your-own RG; must be set.
  EOT
  default = null
}

variable "cost_center" {
  type        = string
  description = "Cost center code applied to every resource as a tag."
  default     = "unassigned"
}

variable "default_tags" {
  type        = map(string)
  description = "Baseline tags merged onto every resource. Recommend: owner, team, ticket."
  default     = {}
}

# ── Feature Flags ─────────────────────────────────────────────────────────────

variable "features" {
  description = <<-EOT
    Master feature flags. Set any flag to false to skip provisioning that
    resource entirely (the module call uses count = 0).
    Reusable across projects — toggle per project in env/<env>.tfvars.
  EOT
  type = object({
    # ── Foundation ────────────────────────────────────────────────────────────
    enable_resource_group     = optional(bool, true)
    enable_vnet               = optional(bool, true)
    enable_nsg                = optional(bool, true)
    enable_log_analytics      = optional(bool, true)
    enable_app_insights       = optional(bool, true)   # Application Insights — linked to LAW; false to skip

    # ── Platform Services ─────────────────────────────────────────────────────
    enable_key_vault          = optional(bool, true)
    enable_storage_account    = optional(bool, true)
    enable_container_registry = optional(bool, false)
    enable_acr_pe                    = optional(bool, true)   # false in dev (Basic SKU); true in prod (Premium)
    enable_service_bus_pe           = optional(bool, false)  # requires Premium SKU — false for Standard/Basic
    enable_ai_search_pe             = optional(bool, true)   # false when Foundry on same account has no VNet injection (Standard Agent blocked)
    enable_openai_pe                = optional(bool, true)   # false to allow public access; true in UAT/Prod
    enable_document_intelligence_pe = optional(bool, true)   # false to allow public access; true in UAT/Prod
    enable_ai_foundry_pe            = optional(bool, true)   # false to allow public access; true in UAT/Prod

    # ── Private Endpoints (master switch — controls all PE + DNS zone modules)
    # Set false in dev to avoid Premium SKU costs; true in UAT/Prod always.
    enable_private_endpoints  = optional(bool, false)

    # ── Data Services ─────────────────────────────────────────────────────────
    enable_sql_database       = optional(bool, false)
    enable_cosmos_db          = optional(bool, false)
    enable_service_bus        = optional(bool, false)

    # ── AI Workloads ──────────────────────────────────────────────────────────
    enable_openai                = optional(bool, false)
    enable_ai_search             = optional(bool, false)
    enable_document_intelligence = optional(bool, false)

    # ── Application Services ──────────────────────────────────────────────────
    enable_container_apps     = optional(bool, false)
    enable_app_service        = optional(bool, false)  # App Service Plan + Web Apps (BE APIs)
    enable_function_app_flex   = optional(bool, false)
    enable_api_management  = optional(bool, false)

    # ── Client Tier ───────────────────────────────────────────────────────────
    enable_static_web_app = optional(bool, false)
    enable_front_door     = optional(bool, false)
    enable_ai_foundry     = optional(bool, false)
    # ── DevOps Infrastructure ────────────────────────────────────
    enable_vm = optional(bool, false)  # self-hosted ADO agent VM in snet-agents
  })
  default = {}
}

# ── Module Configurations ──────────────────────────────────────────────────────
# Typed at `any` here for flexibility; each child module applies its own
# strict type constraint and validation. Set to null to use module defaults.

variable "vnet_config" {
  description = "Virtual Network configuration passed to the az_vnet module."
  type = object({
    name          = optional(string, null)
    address_space = list(string)
    dns_servers   = optional(list(string), [])
    ddos_protection_plan = optional(object({
      id     = string
      enable = bool
    }), null)
    subnets = list(object({
      name             = string
      address_prefixes = list(string)
      service_endpoints = optional(list(string), [])
      # "Disabled" | "Enabled" | "NetworkSecurityGroupEnabled" | "RouteTableEnabled"
      private_endpoint_network_policies             = optional(string, "Disabled")
      private_link_service_network_policies_enabled = optional(bool, false)
      nsg_id         = optional(string, null)
      route_table_id = optional(string, null)
      delegations = optional(list(object({
        name         = string
        service_name = string
        actions      = optional(list(string), [])
      })), [])
    }))
  })
  default = null
}

variable "nsg_config" {
  description = "NSG configuration passed to the az_nsg module."
  type        = any
  default     = null
}

variable "key_vault_config" {
  description = "Key Vault configuration passed to the az_key_vault module."
  type        = any
  default     = null
}

variable "storage_config" {
  description = "Storage Account configuration passed to the az_storage_account module."
  type        = any
  default     = null
}

variable "log_analytics_config" {
  description = "Log Analytics Workspace configuration passed to the az_log_analytics module."
  type        = any
  default     = null
}

variable "acr_config" {
  description = "Container Registry configuration passed to the az_container_registry module."
  type        = any
  default     = null
}

variable "openai_config" {
  description = "Azure OpenAI Service configuration passed to the az_openai module."
  type        = any
  default     = null
}

variable "ai_search_config" {
  description = "Azure AI Search configuration passed to the az_ai_search module."
  type        = any
  default     = null
}

# ── New Service Configs ───────────────────────────────────────────────────────

variable "sql_config" {
  description = "Azure SQL Server + Database configuration passed to az_sql_database module."
  type        = any
  default     = null
}

variable "cosmos_config" {
  description = "Cosmos DB configuration passed to az_cosmos_db module."
  type        = any
  default     = null
}

variable "service_bus_config" {
  description = "Service Bus configuration passed to az_service_bus module."
  type        = any
  default     = null
}

variable "aca_config" {
  description = "Container Apps configuration passed to az_container_apps module."
  type        = any
  default     = null
}

variable "flex_function_config" {
  description = "Flex Consumption (FC1) function app configuration passed to az_function_app_flex module."
  type        = any
  default     = null
}

variable "app_service_config" {
  description = "App Service Plan + Web Apps configuration passed to az_app_service module."
  type        = any
  default     = null
}

variable "apim_config" {
  description = "API Management configuration passed to az_api_management module."
  type        = any
  default     = null
}

variable "swa_config" {
  description = "Static Web App configuration passed to az_static_web_app module."
  type        = any
  default     = null
}

variable "front_door_config" {
  description = "Front Door configuration passed to az_front_door module."
  type        = any
  default     = null
}

variable "vm_config" {
  description = "Self-hosted Azure DevOps agent VM configuration (az_vm module)."
  type        = any
  default     = null
}

variable "doc_intelligence_config" {
  description = "Document Intelligence configuration passed to az_document_intelligence module."
  type        = any
  default     = null
}

variable "foundry_config" {
  description = "AI Foundry (AIServices) configuration passed to az_ai_foundry module."
  type        = any
  default     = null
}

# ── App Environment Variables (non-secret) ────────────────────────────────────
# Plain key=value settings injected into Function Apps and Container Apps.
# Put NON-SENSITIVE config here: feature flags, endpoint URLs, config strings.
# Source file: env/<env>-app.tfvars
# Usage: terraform apply -var-file=env/dev.tfvars -var-file=env/dev-app.tfvars -var-file=env/dev-secrets.tfvars
variable "app_env_vars" {
  description = "Non-secret environment variables shared across all app services (Function Apps, Container Apps)."
  type        = map(string)
  default     = {}
}

variable "flex_app_env_vars" {
  description = "Non-secret environment variables for the Flex Consumption (Python) function apps. Kept separate from app_env_vars to avoid leaking .NET vars into Python apps."
  type        = map(string)
  default     = {}
}

# ── Key Vault Secret Definitions ──────────────────────────────────────────────
# Declares WHICH secrets must exist in Key Vault.
# Terraform creates the secret slot on first apply with a placeholder value.
# The REAL value is then set in the KV portal / pipeline — Terraform will never
# overwrite it on subsequent applies (lifecycle.ignore_changes = [value]).
# Source file: env/<env>-secrets.tfvars
#
# Example:
#   kv_secret_definitions = [
#     { name = "openai-api-key",  placeholder = "REPLACE_ME", description = "Azure OpenAI API key" },
#     { name = "sql-connstring",  placeholder = "REPLACE_ME", description = "SQL connection string" }
#   ]
variable "kv_secret_definitions" {
  description = "Secrets to provision in Key Vault. Value is a placeholder — replace in KV after deploy."
  type = list(object({
    name        = string
    placeholder = optional(string, "REPLACE_ME")
    description = optional(string, "")
  }))
  default   = []
  sensitive = false  # names are not sensitive; values never leave KV
}
