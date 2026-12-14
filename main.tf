###############################################################################
# Root Module — Full architecture orchestration with private endpoint wiring
#
# Usage:
#   terraform init  -backend-config=backend/<env>.hcl
#   terraform plan  -var-file=env/<env>.tfvars
#   terraform apply -var-file=env/<env>.tfvars
#
# Architecture layers (from design doc):
#   Client Tier        : Static Web Apps, API Management, Front Door, Entra ID
#   Content Management : Azure Functions, Document Intelligence
#   Validation Engine  : OpenAI, AI Search, Container Apps, Cosmos DB, Azure ML
#   Rules Archive      : Azure SQL, Azure Functions
#   Knowledge Library  : Blob Storage, AI Search, Azure SQL
#   Platform Services  : Key Vault, Log Analytics/App Insights, ACR
#
# Private Endpoint Strategy:
#   ALL data-plane services have private endpoints in snet-private-endpoints.
#   public_network_access_enabled = false on all services in UAT/Prod.
#   Secrets accessed exclusively via Managed Identity → Key Vault.
#   No connection strings in app settings — only KV references.
#
# Feature flags in env/<env>.tfvars control what gets provisioned.
# Set features.enable_* = false to completely skip that module (count = 0).
###############################################################################

locals {
  name_prefix = lower("${var.project_name}-${var.environment}")

  common_tags = merge(
    var.default_tags,
    {
      environment  = var.environment
      project      = var.project_name
      managed_by   = "terraform"
      cloud_target = var.azure_environment   # "public" | "usgovernment"
      cost_center  = var.cost_center
    }
  )

  resource_group_name = try(module.resource_group[0].name, var.resource_group_name)

  # Subnet references — resolved after VNet module runs
  pe_subnet_id   = try(module.vnet[0].subnet_ids["snet-private-endpoints"], null)
  app_subnet_id  = try(module.vnet[0].subnet_ids["snet-app"], null)
  func_flex_subnet_id = try(module.vnet[0].subnet_ids["snet-func-flex"], null)
  data_subnet_id      = try(module.vnet[0].subnet_ids["snet-data"], null)
  web_subnet_id       = try(module.vnet[0].subnet_ids["snet-web"], null)
  apim_subnet_id      = try(module.vnet[0].subnet_ids["snet-apim"], null)
  vnet_id        = try(module.vnet[0].vnet_id, null)

  # ── Private DNS Zone Names ────────────────────────────────────────────────
  # Zone names differ between Public and Azure Government.
  # Switching azure_environment = "usgovernment" is the ONLY change needed.
  dns_zones = var.azure_environment == "usgovernment" ? {
    key_vault           = "privatelink.vaultcore.usgovcloudapi.net"
    blob                = "privatelink.blob.core.usgovcloudapi.net"
    queue               = "privatelink.queue.core.usgovcloudapi.net"
    sql                 = "privatelink.database.usgovcloudapi.net"
    cosmos              = "privatelink.documents.azure.us"
    service_bus         = "privatelink.servicebus.usgovcloudapi.net"
    openai              = "privatelink.openai.azure.us"
    cognitive_services  = "privatelink.cognitiveservices.azure.us"
    ai_search           = "privatelink.search.azure.us"
    acr                 = "privatelink.azurecr.us"
    sites               = "privatelink.azurewebsites.us"
  } : {
    key_vault           = "privatelink.vaultcore.azure.net"
    blob                = "privatelink.blob.core.windows.net"
    queue               = "privatelink.queue.core.windows.net"
    sql                 = "privatelink.database.windows.net"
    cosmos              = "privatelink.documents.azure.com"
    service_bus         = "privatelink.servicebus.windows.net"
    openai              = "privatelink.openai.azure.com"
    cognitive_services  = "privatelink.cognitiveservices.azure.com"
    ai_search           = "privatelink.search.windows.net"
    acr                 = "privatelink.azurecr.io"
    sites               = "privatelink.azurewebsites.net"
  }

  # VNet link block reused by every DNS zone module
  vnet_link = local.vnet_id != null ? [{
    name               = "${local.name_prefix}-vnet-link"
    virtual_network_id = local.vnet_id
  }] : []

  # ── Front Door — auto-resolve SWA hostname ───────────────────────────────
  # When host_name = null in tfvars, replace with the live SWA default_hostname
  # output. Terraform resolves this at plan time after creating the SWA resource.
  # No manual two-step apply needed — dependency is inferred automatically.
  _swa_hostname = try(module.static_web_app[0].default_hostname, null)

  front_door_config_resolved = var.front_door_config == null ? null : merge(
    var.front_door_config,
    {
      origin_groups = [
        for og in var.front_door_config.origin_groups : merge(og, {
          origins = [
            for o in og.origins : merge(o, {
              host_name = o.host_name != null ? o.host_name : local._swa_hostname
            })
          ]
        })
      ]
    }
  )

  # ── App Service PE map — one PE per web app ──────────────────────────────
  _web_pe_map = (
    var.features.enable_private_endpoints && var.features.enable_app_service
    ? toset([for app in try(var.app_service_config.web_apps, []) : app.name])
    : toset([])
  )

  # ── Flex Function App PE map — one PE per flex app ───────────────────────
  _flex_pe_map = (
    var.features.enable_private_endpoints && var.features.enable_function_app_flex
    ? toset([for app in try(var.flex_function_config.function_apps, []) : app.name])
    : toset([])
  )
}

##############################################################################
# LAYER 0 — Foundation
##############################################################################

module "resource_group" {
  source = "./modules/az_resource_group"
  count  = var.features.enable_resource_group ? 1 : 0

  name     = coalesce(var.resource_group_name, "${local.name_prefix}-rg")
  location = var.location
  tags     = local.common_tags
}

module "vnet" {
  source = "./modules/az_vnet"
  count  = var.features.enable_vnet ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  vnet_config         = var.vnet_config

  depends_on = [module.resource_group]
}

module "nsg" {
  source = "./modules/az_nsg"
  count  = var.features.enable_nsg ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  nsg_config          = var.nsg_config

  depends_on = [module.vnet]
}

# ── NSG → Subnet Associations (dynamic — driven by subnet_name in nsg_config) ──
resource "azurerm_subnet_network_security_group_association" "nsg_assoc" {
  for_each = {
    for nsg in var.nsg_config.nsgs : nsg.name => nsg
    if lookup(nsg, "subnet_name", null) != null && var.features.enable_vnet && var.features.enable_nsg
  }

  subnet_id                 = module.vnet[0].subnet_ids[each.value.subnet_name]
  network_security_group_id = module.nsg[0].nsg_ids[each.value.name]

  depends_on = [module.vnet, module.nsg]
}

module "log_analytics" {
  source = "./modules/az_log_analytics"
  count  = var.features.enable_log_analytics ? 1 : 0

  resource_group_name  = local.resource_group_name
  location             = var.location
  project_name         = var.project_name
  environment          = var.environment
  tags                 = local.common_tags
  log_analytics_config = var.log_analytics_config
  enable_app_insights  = var.features.enable_app_insights

  depends_on = [module.resource_group]
}

##############################################################################
# LAYER 1 — Private DNS Zones
# One zone per service type. Zone names auto-resolve for Public vs Gov cloud.
# All zones linked to the project VNet so private endpoint IPs resolve inside.
##############################################################################

module "dns_key_vault" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_key_vault ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.key_vault
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_blob" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_storage_account ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.blob
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

# Storage queue zone — required by Function App (Flex Consumption) for trigger coordination
module "dns_queue" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_storage_account ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.queue
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_sql" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_sql_database ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.sql
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_cosmos" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_cosmos_db ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.cosmos
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_service_bus" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_service_bus ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.service_bus
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_openai" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_openai ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.openai
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_cognitive" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && (
    var.features.enable_document_intelligence ||
    var.features.enable_ai_foundry
  ) ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.cognitive_services
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_ai_search" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_ai_search && var.features.enable_ai_search_pe ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.ai_search
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

module "dns_acr" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && var.features.enable_acr_pe ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.acr
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

# Shared DNS zone for all "sites" resources — Function Apps, App Service, Flex App
module "dns_sites" {
  source = "./modules/az_private_dns_zone"
  count  = var.features.enable_private_endpoints && (var.features.enable_app_service || var.features.enable_function_app_flex) ? 1 : 0

  resource_group_name   = local.resource_group_name
  zone_name             = local.dns_zones.sites
  virtual_network_links = local.vnet_link
  tags                  = local.common_tags
  depends_on            = [module.vnet]
}

##############################################################################
# LAYER 2 — Platform Services (Key Vault, Storage, Log Analytics, ACR)
##############################################################################

# ── Key Vault ─────────────────────────────────────────────────────────────────
# RBAC authorization (enable_rbac_authorization = true) — no access policies.
# All services authenticate via System-Assigned Managed Identity.
# Secrets / connection strings stored here — accessed at runtime via:
#   @Microsoft.KeyVault(SecretUri=https://<kv>.vault.azure.net/secrets/<name>/)
module "key_vault" {
  source = "./modules/az_key_vault"
  count  = var.features.enable_key_vault ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tenant_id           = var.tenant_id
  tags                = local.common_tags
  key_vault_config    = var.key_vault_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Key Vault (CRITICAL: all KV traffic stays within VNet)
module "pe_key_vault" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_key_vault ? 1 : 0

  name                = "${local.name_prefix}-kv-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.key_vault[0].key_vault_id
  subresource_name    = "vault"
  private_dns_zone_id = module.dns_key_vault[0].zone_id
  tags                = local.common_tags

  depends_on = [module.key_vault, module.dns_key_vault]
}

# ── Key Vault Secrets (slots declared in env/<env>-secrets.tfvars) ─────────────
# Creates the secret ENTRY in KV with a placeholder value on first apply.
# lifecycle.ignore_changes = [value] prevents Terraform from overwriting the
# real secret value after it has been populated in KV by a human or pipeline.
# Apps reference secrets via @Microsoft.KeyVault(SecretUri=...) — not the value here.
resource "azurerm_key_vault_secret" "secret" {
  for_each = {
    for s in var.kv_secret_definitions : s.name => s
    if var.features.enable_key_vault
  }

  name            = each.value.name
  value           = each.value.placeholder  # placeholder only — replace in KV after deploy
  key_vault_id    = module.key_vault[0].key_vault_id
  content_type    = each.value.description  # stored as metadata, not the secret itself
  expiration_date = null                    # no expiry by default — set in prod if required

  lifecycle {
    # CRITICAL: do not overwrite real values on subsequent applies.
    # Once a human/pipeline sets the real value in KV, Terraform leaves it alone.
    ignore_changes = [value]
  }

  depends_on = [module.key_vault, module.pe_key_vault]
}

module "storage_account" {
  source = "./modules/az_storage_account"
  count  = var.features.enable_storage_account ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  storage_config      = var.storage_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Storage Blob
module "pe_storage_blob" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_storage_account ? 1 : 0

  name                = "${local.name_prefix}-st-blob-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.storage_account[0].storage_account_id
  subresource_name    = "blob"
  private_dns_zone_id = module.dns_blob[0].zone_id
  tags                = local.common_tags

  depends_on = [module.storage_account, module.dns_blob]
}

# Private Endpoint — Storage Queue
# Required by Function App (Flex Consumption) — uses storage queues internally
# for trigger coordination and Durable Functions. Without this PE, Function App
# triggers fail when storage has public_network_access_enabled = false.
module "pe_storage_queue" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_storage_account ? 1 : 0

  name                = "${local.name_prefix}-st-queue-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.storage_account[0].storage_account_id
  subresource_name    = "queue"
  private_dns_zone_id = module.dns_queue[0].zone_id
  tags                = local.common_tags

  depends_on = [module.storage_account, module.dns_queue]
}

module "container_registry" {
  source = "./modules/az_container_registry"
  count  = var.features.enable_container_registry ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  acr_config          = var.acr_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Container Registry
module "pe_acr" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_acr_pe ? 1 : 0

  name                = "${local.name_prefix}-acr-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.container_registry[0].acr_id
  subresource_name    = "registry"
  private_dns_zone_id = module.dns_acr[0].zone_id
  tags                = local.common_tags

  depends_on = [module.container_registry, module.dns_acr]
}

##############################################################################
# LAYER 3 — Data Services (SQL, Cosmos DB, Service Bus)
##############################################################################

module "sql_database" {
  source = "./modules/az_sql_database"
  count  = var.features.enable_sql_database ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  sql_config          = var.sql_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Azure SQL (data-plane calls never leave VNet)
module "pe_sql" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_sql_database ? 1 : 0

  name                = "${local.name_prefix}-sql-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.sql_database[0].sql_server_id
  subresource_name    = "sqlServer"
  private_dns_zone_id = module.dns_sql[0].zone_id
  tags                = local.common_tags

  depends_on = [module.sql_database, module.dns_sql]
}

# Auto-write SQL admin password to KV — only when SQL auth is enabled (enable_ad_auth_only = false).
# Terraform owns this value (it generated it). No ignore_changes needed.
# Apps reference via kv_secrets: { env_key = "SqlDb__AdminPassword", secret_name = "sql-admin-password" }
resource "azurerm_key_vault_secret" "sql_admin_password" {
  count = (
    var.features.enable_sql_database &&
    var.features.enable_key_vault &&
    !try(var.sql_config.enable_ad_auth_only, false)
  ) ? 1 : 0

  name         = "sql-admin-password"
  value        = module.sql_database[0].admin_password
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "SQL admin password — managed by Terraform, do not edit manually"

  depends_on = [module.sql_database, module.key_vault, module.pe_key_vault]
}

module "cosmos_db" {
  source = "./modules/az_cosmos_db"
  count  = var.features.enable_cosmos_db ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  cosmos_config       = var.cosmos_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Cosmos DB (SQL API sub-resource)
module "pe_cosmos" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_cosmos_db ? 1 : 0

  name                = "${local.name_prefix}-cosmos-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.cosmos_db[0].cosmos_account_id
  subresource_name    = "Sql"
  private_dns_zone_id = module.dns_cosmos[0].zone_id
  tags                = local.common_tags

  depends_on = [module.cosmos_db, module.dns_cosmos]
}

module "service_bus" {
  source = "./modules/az_service_bus"
  count  = var.features.enable_service_bus ? 1 : 0

  resource_group_name  = local.resource_group_name
  location             = var.location
  project_name         = var.project_name
  environment          = var.environment
  tags                 = local.common_tags
  service_bus_config   = var.service_bus_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Service Bus (Gate 3 routing stays within VNet)
module "pe_service_bus" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_service_bus && var.features.enable_service_bus_pe ? 1 : 0

  name                = "${local.name_prefix}-sb-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.service_bus[0].namespace_id
  subresource_name    = "namespace"
  private_dns_zone_id = module.dns_service_bus[0].zone_id
  tags                = local.common_tags

  depends_on = [module.service_bus, module.dns_service_bus]
}

##############################################################################
# AUTO-KV WRITES — Tier 1 secrets
# Terraform created these resources so it knows all sensitive values.
# Each block writes the real value directly to KV. No placeholders.
# No lifecycle.ignore_changes — Terraform fully owns these values.
# Apps wire them via kv_secrets in flex_function_config / aca_config in tfvars.
##############################################################################

locals {
  _kv_enabled = var.features.enable_key_vault
  _sql_auth   = var.features.enable_sql_database && !try(var.sql_config.enable_ad_auth_only, false)
}

# SQL connection strings — built from FQDN + admin login + random password
resource "azurerm_key_vault_secret" "sql_connstring" {
  for_each = (local._kv_enabled && local._sql_auth) ? {
    for db in try(var.sql_config.databases, []) : db.name => db
  } : {}

  name  = "sql-connstring-${each.key}"
  value = "Server=tcp:${module.sql_database[0].sql_server_fqdn},1433;Database=${each.key};User ID=${try(var.sql_config.admin_login, "sqladmin")};Password=${module.sql_database[0].admin_password};Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "SQL connection string for database ${each.key} — managed by Terraform"

  depends_on = [module.sql_database, module.key_vault, module.pe_key_vault]
}

# Storage primary connection string
resource "azurerm_key_vault_secret" "storage_connstring" {
  count        = local._kv_enabled && var.features.enable_storage_account ? 1 : 0
  name         = "storage-connection-string"
  value        = module.storage_account[0].primary_connection_string
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "Storage Account primary connection string — managed by Terraform"

  depends_on = [module.storage_account, module.key_vault, module.pe_key_vault]
}

# Service Bus primary connection string
resource "azurerm_key_vault_secret" "servicebus_connstring" {
  count        = local._kv_enabled && var.features.enable_service_bus ? 1 : 0
  name         = "servicebus-connection-string"
  value        = module.service_bus[0].primary_connection_string
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "Service Bus primary connection string — managed by Terraform"

  depends_on = [module.service_bus, module.key_vault, module.pe_key_vault]
}

# Cosmos DB primary key
resource "azurerm_key_vault_secret" "cosmos_primary_key" {
  count        = local._kv_enabled && var.features.enable_cosmos_db ? 1 : 0
  name         = "cosmos-primary-key"
  value        = module.cosmos_db[0].primary_key
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "Cosmos DB account primary key — managed by Terraform"

  depends_on = [module.cosmos_db, module.key_vault, module.pe_key_vault]
}

# Azure OpenAI API key
resource "azurerm_key_vault_secret" "openai_api_key" {
  count        = local._kv_enabled && var.features.enable_openai ? 1 : 0
  name         = "openai-api-key"
  value        = module.openai[0].primary_access_key
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "Azure OpenAI primary access key — managed by Terraform"

  depends_on = [module.openai, module.key_vault, module.pe_key_vault]
}

# AI Search admin key (index management) and query key (app reads)
resource "azurerm_key_vault_secret" "ai_search_admin_key" {
  count        = local._kv_enabled && var.features.enable_ai_search ? 1 : 0
  name         = "ai-search-admin-key"
  value        = module.ai_search[0].primary_key
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "AI Search primary admin key — managed by Terraform"

  depends_on = [module.ai_search, module.key_vault, module.pe_key_vault]
}

resource "azurerm_key_vault_secret" "ai_search_query_key" {
  count        = local._kv_enabled && var.features.enable_ai_search ? 1 : 0
  name         = "ai-search-query-key"
  value        = module.ai_search[0].secondary_key
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "AI Search secondary key (query-only for app) — managed by Terraform"

  depends_on = [module.ai_search, module.key_vault, module.pe_key_vault]
}

# AI Foundry primary access key — used by Flex Function App (AZURE_OPENAI_API_KEY).
resource "azurerm_key_vault_secret" "foundry_api_key" {
  count        = local._kv_enabled && var.features.enable_ai_foundry ? 1 : 0
  name         = "foundry-api-key"
  value        = module.ai_foundry[0].primary_access_key
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "AI Foundry primary access key — managed by Terraform"

  depends_on = [module.ai_foundry, module.key_vault, module.pe_key_vault]
}

# Application Insights connection string — shared by all apps (Container Apps, Function Apps, App Service).
# Apps read via APPLICATIONINSIGHTS_CONNECTION_STRING env var → KV reference at runtime.
resource "azurerm_key_vault_secret" "appinsights_connstring" {
  count        = local._kv_enabled && var.features.enable_log_analytics && var.features.enable_app_insights ? 1 : 0
  name         = "appinsights-connection-string"
  value        = module.log_analytics[0].app_insights_connection_string
  key_vault_id = module.key_vault[0].key_vault_id
  content_type = "Application Insights connection string — managed by Terraform"

  depends_on = [module.log_analytics, module.key_vault, module.pe_key_vault]
}

##############################################################################
# LAYER 4 — AI Services (OpenAI, AI Search, Document Intelligence, ML)
##############################################################################

module "openai" {
  source = "./modules/az_openai"
  count  = var.features.enable_openai ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  openai_config       = var.openai_config

  depends_on = [module.resource_group, module.key_vault]
}

# Private Endpoint — Azure OpenAI (no public model API calls in UAT/Prod)
# Set enable_openai_pe = false to allow public access (dev/demo).
module "pe_openai" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_openai && var.features.enable_openai_pe ? 1 : 0

  name                = "${local.name_prefix}-oai-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.openai[0].openai_id
  subresource_name    = "account"
  private_dns_zone_id = module.dns_openai[0].zone_id
  tags                = local.common_tags

  depends_on = [module.openai, module.dns_openai]
}

module "document_intelligence" {
  source = "./modules/az_document_intelligence"
  count  = var.features.enable_document_intelligence ? 1 : 0

  resource_group_name     = local.resource_group_name
  location                = var.location
  project_name            = var.project_name
  environment             = var.environment
  tags                    = local.common_tags
  doc_intelligence_config = var.doc_intelligence_config

  depends_on = [module.resource_group]
}

# Private Endpoint — Document Intelligence
# Set enable_document_intelligence_pe = false to allow public access (dev/demo).
module "pe_document_intelligence" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_document_intelligence && var.features.enable_document_intelligence_pe ? 1 : 0

  name                = "${local.name_prefix}-docint-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.document_intelligence[0].id
  subresource_name    = "account"
  private_dns_zone_id = module.dns_cognitive[0].zone_id
  tags                = local.common_tags

  depends_on = [module.document_intelligence, module.dns_cognitive]
}

module "ai_search" {
  source = "./modules/az_ai_search"
  count  = var.features.enable_ai_search ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  ai_search_config    = var.ai_search_config

  depends_on = [module.resource_group]
}

# Private Endpoint — AI Search (vector index + Knowledge Library stays private)
# Disabled when Foundry account on same resource has no VNet injection — Foundry agent
# runtime detects any PE on AI Search and requires Capability Host (Standard Agent).
# Set enable_ai_search_pe = false to let Foundry prompt agents reach AI Search publicly.
module "pe_ai_search" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_ai_search && var.features.enable_ai_search_pe ? 1 : 0

  name                = "${local.name_prefix}-srch-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.ai_search[0].ai_search_id
  subresource_name    = "searchService"
  private_dns_zone_id = module.dns_ai_search[0].zone_id
  tags                = local.common_tags

  depends_on = [module.ai_search, module.dns_ai_search]
}

##############################################################################
# LAYER 5 — Application Services (Container Apps, Functions, APIM)
##############################################################################

module "container_apps" {
  source = "./modules/az_container_apps"
  count  = var.features.enable_container_apps ? 1 : 0

  resource_group_name        = local.resource_group_name
  location                   = var.location
  project_name               = var.project_name
  environment                = var.environment
  tags                       = local.common_tags
  aca_config                 = var.aca_config
  global_app_env_vars        = var.app_env_vars
  log_analytics_workspace_id = try(module.log_analytics[0].workspace_id, "")
  infrastructure_subnet_id   = local.app_subnet_id
  key_vault_uri              = try(module.key_vault[0].key_vault_uri, "")

  depends_on = [module.vnet, module.log_analytics, module.key_vault]
}

# ── Flex Consumption Function Apps (FC1) ──────────────────────────────────────
module "function_app_flex" {
  source = "./modules/az_function_app_flex"
  count  = var.features.enable_function_app_flex ? 1 : 0

  resource_group_name                    = local.resource_group_name
  location                               = var.location
  project_name                           = var.project_name
  environment                            = var.environment
  tags                                   = local.common_tags
  function_config                        = var.flex_function_config
  storage_account_id                     = try(module.storage_account[0].storage_account_id, "")
  storage_account_blob_endpoint          = try(module.storage_account[0].primary_blob_endpoint, "")
  vnet_integration_subnet_id             = local.func_flex_subnet_id
  global_app_env_vars                    = var.flex_app_env_vars
  key_vault_uri                          = try(module.key_vault[0].key_vault_uri, "")
  application_insights_connection_string = try(module.log_analytics[0].app_insights_connection_string, "")

  depends_on = [module.storage_account, module.vnet, module.key_vault, module.log_analytics]
}

# Inbound PE for Flex Function App — same privatelink.azurewebsites.net zone as App Service.
# dev: enable_private_endpoints=false → _flex_pe_map is empty → no PE created (code present, dormant).
module "pe_function_app_flex" {
  source   = "./modules/az_private_endpoint"
  for_each = local._flex_pe_map

  name                = "${local.name_prefix}-${replace(each.key, "_", "-")}-flex-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.function_app_flex[0].function_app_ids[each.key]
  subresource_name    = "sites"
  private_dns_zone_id = module.dns_sites[0].zone_id
  tags                = local.common_tags

  depends_on = [module.function_app_flex, module.dns_sites]
}

# ── App Service Web Apps (BE APIs) ────────────────────────────────────────────
# Replaces Container Apps for BE API hosting.
# One shared App Service Plan + dynamic web apps (Linux, container or code).
# ACR image pull via AcrPull role on each web app's System-Assigned MI.
module "app_service" {
  source = "./modules/az_app_service"
  count  = var.features.enable_app_service ? 1 : 0

  resource_group_name             = local.resource_group_name
  location                        = var.location
  project_name                    = var.project_name
  environment                     = var.environment
  tags                            = local.common_tags
  app_service_config              = var.app_service_config
  global_app_env_vars             = var.app_env_vars
  vnet_integration_subnet_id      = local.web_subnet_id
  key_vault_uri                   = try(module.key_vault[0].key_vault_uri, "")
  app_insights_connection_string  = try(module.log_analytics[0].app_insights_connection_string, "")

  depends_on = [module.vnet, module.key_vault, module.log_analytics]
}

# Inbound PE — locks App Service behind the VNet; APIM (VNet-injected) reaches it via private IP.
# dev: enable_private_endpoints=false → _web_pe_map is empty → no PE created (code present, dormant).
# demo/prod: enable_private_endpoints=true → PE created per web app.
module "pe_app_service" {
  source   = "./modules/az_private_endpoint"
  for_each = local._web_pe_map

  name                = "${local.name_prefix}-${replace(each.key, "_", "-")}-web-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.app_service[0].web_app_ids[each.key]
  subresource_name    = "sites"
  private_dns_zone_id = module.dns_sites[0].zone_id
  tags                = local.common_tags

  depends_on = [module.app_service, module.dns_sites]
}

module "api_management" {
  source = "./modules/az_api_management"
  count  = var.features.enable_api_management ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  apim_config         = var.apim_config
  apim_subnet_id      = local.apim_subnet_id
  app_insights_instrumentation_key = try(module.log_analytics[0].app_insights_instrumentation_key, "")

  depends_on = [module.vnet, module.key_vault, azurerm_subnet_network_security_group_association.nsg_assoc]
}

# LAYER 6 — Client Tier (Static Web Apps, Front Door)
##############################################################################

module "static_web_app" {
  source = "./modules/az_static_web_app"
  count  = var.features.enable_static_web_app ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  swa_config          = var.swa_config

  depends_on = [module.resource_group]
}

module "front_door" {
  source = "./modules/az_front_door"
  count  = var.features.enable_front_door ? 1 : 0

  resource_group_name = local.resource_group_name
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  # Use resolved config — SWA hostname is injected from module output
  # when host_name = null in tfvars (the "auto-resolve" signal)
  front_door_config   = local.front_door_config_resolved

  depends_on = [module.static_web_app, module.api_management]
}

# ── AI Foundry (AIServices) ─────────────────────────────────────────────────
module "ai_foundry" {
  source = "./modules/az_ai_foundry"
  count  = var.features.enable_ai_foundry ? 1 : 0

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  foundry_config      = var.foundry_config

  depends_on = [module.resource_group]
}

# Private Endpoint — AI Foundry (AIServices)
# Uses the same privatelink.cognitiveservices.azure.com zone as Document Intelligence.
# Subresource "account" applies to all azurerm_cognitive_account kinds.
# Set enable_ai_foundry_pe = false to allow public access (dev/demo).
module "pe_ai_foundry" {
  source = "./modules/az_private_endpoint"
  count  = var.features.enable_private_endpoints && var.features.enable_ai_foundry && var.features.enable_ai_foundry_pe ? 1 : 0

  name                = "${local.name_prefix}-foundry-pe"
  resource_group_name = local.resource_group_name
  location            = var.location
  subnet_id           = local.pe_subnet_id
  resource_id         = module.ai_foundry[0].foundry_id
  subresource_name    = "account"
  private_dns_zone_id = module.dns_cognitive[0].zone_id
  tags                = local.common_tags

  depends_on = [module.ai_foundry, module.dns_cognitive]
}

# LAYER 7 — DevOps Infrastructure (Self-Hosted Agent VM)
##############################################################################

module "vm" {
  source   = "./modules/az_vm"
  for_each = var.features.enable_vm ? { for vm in var.vm_config : vm.agent_name_suffix => vm } : {}

  resource_group_name = local.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  tags                = local.common_tags
  vm_config           = each.value
  subnet_id           = module.vnet[0].subnet_ids["snet-agents"]
  key_vault_id        = module.key_vault[0].key_vault_id
  kv_name             = module.key_vault[0].key_vault_name

  # Depends on NSG assoc (networking ready) + KV (SSH key storage + PAT secret)
  depends_on = [module.vnet, module.key_vault, azurerm_subnet_network_security_group_association.nsg_assoc]
}
