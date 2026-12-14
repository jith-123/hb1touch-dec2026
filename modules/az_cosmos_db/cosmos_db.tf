###############################################################################
# az_cosmos_db — Azure Cosmos DB Account
#
# Gov Cloud: Available in usgovvirginia + usgovtexas.
#   API: SQL (Core) — available in Gov. MongoDB/Cassandra also available.
#   Serverless: available in Gov.
#   Private Endpoint: Caller creates PE via az_private_endpoint module.
#
# Usage: Rules Archive + Knowledge Library (vector index via AI Search).
###############################################################################

resource "azurerm_cosmosdb_account" "cosmos" {
  name                          = coalesce(var.cosmos_config.name, "${var.project_name}-${var.environment}-cosmos-db")
  location                      = var.location
  resource_group_name           = var.resource_group_name
  offer_type                    = "Standard"
  kind                          = var.cosmos_config.kind  # "GlobalDocumentDB" | "MongoDB"
  public_network_access_enabled = var.cosmos_config.public_network_access_enabled
  is_virtual_network_filter_enabled = var.cosmos_config.is_virtual_network_filter_enabled

  # local_authentication_disabled = false (default) → keys enabled (dev/demo use key-based auth)
  # local_authentication_disabled = true → Entra ID RBAC only (set explicitly in prod/UAT)
  local_authentication_enabled = !var.cosmos_config.local_authentication_disabled

  consistency_policy {
    consistency_level       = var.cosmos_config.consistency_level
    max_interval_in_seconds = var.cosmos_config.consistency_level == "BoundedStaleness" ? var.cosmos_config.max_interval_in_seconds : null
    max_staleness_prefix    = var.cosmos_config.consistency_level == "BoundedStaleness" ? var.cosmos_config.max_staleness_prefix : null
  }

  # Primary region (required)
  geo_location {
    location          = var.location
    failover_priority = 0
    zone_redundant    = var.cosmos_config.zone_redundant
  }

  # Optional secondary regions (for HA in prod)
  dynamic "geo_location" {
    for_each = var.cosmos_config.secondary_locations
    content {
      location          = geo_location.value.location
      failover_priority = geo_location.value.failover_priority
      zone_redundant    = geo_location.value.zone_redundant
    }
  }

  dynamic "capabilities" {
    for_each = var.cosmos_config.capabilities
    content {
      name = capabilities.value  # e.g. "EnableServerless", "EnableNoSQLVectorSearch"
    }
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# ── Cosmos DB SQL Databases (dynamic) ────────────────────────────────────────
resource "azurerm_cosmosdb_sql_database" "sql_db" {
  for_each = {
    for db in var.cosmos_config.sql_databases : db.name => db
    if var.cosmos_config.kind == "GlobalDocumentDB"
  }

  name                = each.value.name
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.cosmos.name
  throughput          = each.value.serverless ? null : each.value.throughput
}

# ── Cosmos DB SQL Containers (dynamic) ───────────────────────────────────────
resource "azurerm_cosmosdb_sql_container" "sql_cont" {
  for_each = {
    for item in flatten([
      for db in var.cosmos_config.sql_databases : [
        for c in db.containers : merge(c, { db_name = db.name })
      ]
    ]) : "${item.db_name}/${item.name}" => item
    if var.cosmos_config.kind == "GlobalDocumentDB"
  }

  name                  = each.value.name
  resource_group_name   = var.resource_group_name
  account_name          = azurerm_cosmosdb_account.cosmos.name
  database_name         = each.value.db_name
  partition_key_paths   = each.value.partition_key_paths
  partition_key_version = each.value.partition_key_version
  throughput            = each.value.serverless ? null : each.value.throughput

  depends_on = [azurerm_cosmosdb_sql_database.sql_db]
}

# ── Delete lock (optional — prevents accidental destruction) ─────────────────
resource "azurerm_management_lock" "lock" {
  count      = var.cosmos_config.enable_lock ? 1 : 0
  name       = "${var.project_name}-${var.environment}-cosmos-lock"
  scope      = azurerm_cosmosdb_account.cosmos.id
  lock_level = "CanNotDelete"
}
