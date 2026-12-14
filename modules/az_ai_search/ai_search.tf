###############################################################################
# az_ai_search — Azure AI Search (formerly Cognitive Search)
#
# Gov Cloud notes:
#   Region : usgovvirginia
#   SKUs   : basic, standard, standard2, standard3 available in Gov
#            (free tier NOT available in Gov)
#   Auth   : Entra ID RBAC preferred (local_authentication_enabled = false)
#   Private EP: Supported in Gov
###############################################################################

resource "azurerm_search_service" "srch" {
  name                          = coalesce(var.ai_search_config.name, "${var.project_name}-${var.environment}-srch")
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = var.ai_search_config.sku  # "standard" available in Gov
  replica_count                 = var.ai_search_config.replica_count
  partition_count               = var.ai_search_config.partition_count
  public_network_access_enabled = var.ai_search_config.public_network_access_enabled
  local_authentication_enabled  = var.ai_search_config.local_authentication_enabled

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags

  lifecycle {
    # local_authentication_enabled: intentionally ignored so portal-level auth changes
    # (e.g. enabling keys for dev testing) do not cause plan drift or unexpected reverts.
    # To enforce a specific value, remove it from ignore_changes and set it in tfvars.
    # semantic_search_sku: managed in Azure portal; ignored to prevent accidental removal.
    ignore_changes = [
      local_authentication_enabled,
      semantic_search_sku,
    ]
  }
}
