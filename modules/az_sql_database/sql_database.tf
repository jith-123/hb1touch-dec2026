###############################################################################
# az_sql_database — Azure SQL Server + Database(s)
#
# Auth modes (controlled by sql_config.enable_ad_auth_only):
#   true  → Entra ID-only (no SQL logins). Apps use Managed Identity token.
#            Requires post-deploy: CREATE USER [app-mi] FROM EXTERNAL PROVIDER
#   false → SQL auth enabled. Random password generated, stored in Key Vault.
#            Apps use connection string with password from KV secret.
#            AD admin group still set (server-level admin access for DBAs).
#
# Default: enable_ad_auth_only = false — SQL auth on, random password in KV.
# Switch to true in prod once all app MIs are added as DB users.
#
# Gov Cloud: Azure SQL fully available in all Gov regions.
###############################################################################

# Random password for SQL admin — only used when enable_ad_auth_only = false
resource "random_password" "sql_admin" {
  count   = var.sql_config.enable_ad_auth_only ? 0 : 1
  length  = 32
  special = true
  # Meets SQL Server complexity: upper + lower + digit + special
  override_special = "!#$%&*()-_=+[]{}:?"
}

resource "azurerm_mssql_server" "sql_srv" {
  name                          = coalesce(var.sql_config.server_name, "${var.project_name}-${var.environment}-sql")
  location                      = var.location
  resource_group_name           = var.resource_group_name
  version                       = var.sql_config.server_version
  public_network_access_enabled = var.sql_config.public_network_access_enabled
  minimum_tls_version           = "1.2"

  # SQL admin login — only set when AD-only mode is OFF
  administrator_login          = var.sql_config.enable_ad_auth_only ? null : var.sql_config.admin_login
  administrator_login_password = var.sql_config.enable_ad_auth_only ? null : random_password.sql_admin[0].result

  # Entra ID admin — always set (DBA group gets server-level admin access)
  # azuread_authentication_only = true disables SQL auth entirely
  azuread_administrator {
    login_username              = var.sql_config.aad_admin.login_username
    object_id                   = var.sql_config.aad_admin.object_id
    azuread_authentication_only = var.sql_config.enable_ad_auth_only
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# ── Databases (dynamic — one per entry in sql_config.databases) ───────────────
resource "azurerm_mssql_database" "db" {
  for_each = { for db in var.sql_config.databases : db.name => db }

  name      = each.value.name
  server_id = azurerm_mssql_server.sql_srv.id

  sku_name       = each.value.sku_name
  collation      = each.value.collation
  max_size_gb    = each.value.max_size_gb
  zone_redundant = each.value.zone_redundant
  auto_pause_delay_in_minutes = each.value.auto_pause_delay_in_minutes
  min_capacity                = each.value.min_capacity

  dynamic "short_term_retention_policy" {
    for_each = each.value.retention_days > 0 ? [1] : []
    content {
      retention_days           = each.value.retention_days
      backup_interval_in_hours = 12
    }
  }

  tags = var.tags
}

# ── Delete lock on the server (covers all databases underneath) ─────────────
resource "azurerm_management_lock" "lock" {
  count      = var.sql_config.enable_lock ? 1 : 0
  name       = "${var.project_name}-${var.environment}-sql-lock"
  scope      = azurerm_mssql_server.sql_srv.id
  lock_level = "CanNotDelete"
}
