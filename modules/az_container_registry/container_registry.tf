###############################################################################
# az_container_registry — Azure Container Registry
#
# Gov Cloud: Basic / Standard / Premium SKUs available in usgovvirginia.
#            Premium required for private endpoints and geo-replication.
# System-assigned managed identity enabled for pull permissions via RBAC.
###############################################################################

resource "azurerm_container_registry" "acr" {
  name                          = coalesce(var.acr_config.name, "${replace(var.project_name, "-", "")}${var.environment}acr")
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = var.acr_config.sku  # Premium — available in Gov
  admin_enabled                 = var.acr_config.admin_enabled
  public_network_access_enabled = var.acr_config.public_network_access_enabled
  zone_redundancy_enabled       = var.acr_config.zone_redundancy_enabled

  identity {
    type = "SystemAssigned"
  }

  dynamic "georeplications" {
    for_each = var.acr_config.georeplications
    content {
      location                  = georeplications.value.location
      zone_redundancy_enabled   = georeplications.value.zone_redundancy_enabled
      regional_endpoint_enabled = georeplications.value.regional_endpoint_enabled
      tags                      = var.tags
    }
  }

  tags = var.tags
}
