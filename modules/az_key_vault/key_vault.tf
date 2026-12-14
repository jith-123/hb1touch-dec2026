###############################################################################
# az_key_vault — Azure Key Vault
#
# Gov Cloud: standard SKU available in all Azure Government regions.
# RBAC authorization mode (preferred over access policies).
# Network ACLs — set public_network_access_enabled = false + ACLs for prod.
###############################################################################

resource "azurerm_key_vault" "kv" {
  name                = coalesce(var.key_vault_config.name, "${var.project_name}-${var.environment}-kv")
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = var.tenant_id

  sku_name = var.key_vault_config.sku_name  # "standard" — available in Gov

  rbac_authorization_enabled   = var.key_vault_config.enable_rbac_authorization
  purge_protection_enabled     = var.key_vault_config.purge_protection_enabled
  soft_delete_retention_days   = var.key_vault_config.soft_delete_retention_days
  public_network_access_enabled = var.key_vault_config.public_network_access_enabled

  dynamic "network_acls" {
    for_each = var.key_vault_config.network_acls != null ? [var.key_vault_config.network_acls] : []
    content {
      default_action             = network_acls.value.default_action
      bypass                     = network_acls.value.bypass
      ip_rules                   = network_acls.value.ip_rules
      virtual_network_subnet_ids = network_acls.value.virtual_network_subnet_ids
    }
  }

  tags = var.tags
}
