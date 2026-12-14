###############################################################################
# az_ai_foundry — Microsoft AI Foundry (new experience)
#
# Uses the current recommended approach:
#   azurerm_cognitive_account  (kind = "AIServices") = Foundry resource
#   azurerm_cognitive_account_project                = Project under it
#
# Requirements for project creation:
#   - kind                       = "AIServices"
#   - project_management_enabled = true
#   - identity (SystemAssigned)
#   - custom_subdomain_name      (unique per Azure)
#
# Gov Cloud: AIServices available in usgovvirginia.
###############################################################################

resource "azurerm_cognitive_account" "foundry" {
  name                       = coalesce(var.foundry_config.name, "${var.project_name}-${var.environment}-foundry")
  location                   = var.location
  resource_group_name        = var.resource_group_name
  kind                       = "AIServices"
  sku_name                   = var.foundry_config.sku_name
  custom_subdomain_name      = coalesce(var.foundry_config.custom_subdomain_name, "${var.project_name}-${var.environment}-foundry")
  project_management_enabled = true
  public_network_access_enabled = var.foundry_config.public_network_access_enabled

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# ── Projects ──────────────────────────────────────────────────────────────────
resource "azurerm_cognitive_account_project" "project" {
  for_each = { for p in var.foundry_config.projects : p.name => p }

  name                 = each.value.name
  cognitive_account_id = azurerm_cognitive_account.foundry.id
  location             = var.location
  display_name         = each.value.display_name
  description          = each.value.description

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}
