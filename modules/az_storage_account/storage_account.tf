###############################################################################
# az_storage_account — Azure Storage Account
#
# Gov Cloud: Standard_LRS / Standard_GRS available in all Gov regions.
#            Standard_ZRS available in usgovvirginia only.
# Security defaults: TLS 1.2 minimum, no public blob access.
# Name uniqueness: uses random suffix (storage names must be globally unique,
# 3-24 lowercase alphanumeric chars).
###############################################################################

resource "random_string" "storage_suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_storage_account" "sa" {
  name = coalesce(
    var.storage_config.name,
    "st${replace(var.project_name, "-", "")}${var.environment}${random_string.storage_suffix.result}"
  )
  location                 = var.location
  resource_group_name      = var.resource_group_name
  account_tier             = var.storage_config.account_tier
  account_replication_type = var.storage_config.account_replication_type
  account_kind             = var.storage_config.account_kind
  min_tls_version          = var.storage_config.min_tls_version
  allow_nested_items_to_be_public = var.storage_config.allow_nested_items_to_be_public
  public_network_access_enabled   = var.storage_config.public_network_access_enabled
  https_traffic_only_enabled      = true

  blob_properties {
    versioning_enabled = var.storage_config.enable_blob_versioning
    dynamic "delete_retention_policy" {
      for_each = var.storage_config.blob_soft_delete_days > 0 ? [1] : []
      content {
        days = var.storage_config.blob_soft_delete_days
      }
    }

    dynamic "cors_rule" {
      for_each = var.storage_config.cors_rules
      content {
        allowed_origins    = cors_rule.value.allowed_origins
        allowed_methods    = cors_rule.value.allowed_methods
        allowed_headers    = cors_rule.value.allowed_headers
        exposed_headers    = cors_rule.value.exposed_headers
        max_age_in_seconds = cors_rule.value.max_age_in_seconds
      }
    }
  }

  dynamic "network_rules" {
    for_each = var.storage_config.network_rules != null ? [var.storage_config.network_rules] : []
    content {
      default_action             = network_rules.value.default_action
      bypass                     = network_rules.value.bypass
      ip_rules                   = network_rules.value.ip_rules
      virtual_network_subnet_ids = network_rules.value.virtual_network_subnet_ids
    }
  }

  tags = var.tags
}

# ── Delete lock (optional — prevents accidental destruction) ─────────────────
resource "azurerm_management_lock" "lock" {
  count      = var.storage_config.enable_lock ? 1 : 0
  name       = "${var.project_name}-${var.environment}-storage-lock"
  scope      = azurerm_storage_account.sa.id
  lock_level = "CanNotDelete"
}

# ── Containers (dynamic — zero or more) ───────────────────────────────────────
resource "azurerm_storage_container" "container" {
  for_each = { for c in var.storage_config.containers : c.name => c }

  name                  = each.value.name
  storage_account_id    = azurerm_storage_account.sa.id
  container_access_type = each.value.access_type  # "private" | "blob" | "container"
}
