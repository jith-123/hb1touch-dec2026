###############################################################################
# az_private_dns_zone — Private DNS Zone + VNet Link
#
# Gov Cloud: All zone names differ. The CALLER must pass the correct zone_name
# based on azure_environment. main.tf resolves this via a locals{} dns_zones map.
#
# Public → Government zone name mappings:
#   privatelink.vaultcore.azure.net          → privatelink.vaultcore.usgovcloudapi.net
#   privatelink.blob.core.windows.net        → privatelink.blob.core.usgovcloudapi.net
#   privatelink.queue.core.windows.net       → privatelink.queue.core.usgovcloudapi.net
#   privatelink.database.windows.net         → privatelink.database.usgovcloudapi.net
#   privatelink.documents.azure.com          → privatelink.documents.azure.us
#   privatelink.servicebus.windows.net       → privatelink.servicebus.usgovcloudapi.net
#   privatelink.search.windows.net           → privatelink.search.azure.us
#   privatelink.openai.azure.com             → privatelink.openai.azure.us
#   privatelink.cognitiveservices.azure.com  → privatelink.cognitiveservices.azure.us
#   privatelink.azurecr.io                   → privatelink.azurecr.us
#   privatelink.azurewebsites.net            → privatelink.azurewebsites.us
###############################################################################

resource "azurerm_private_dns_zone" "zone" {
  name                = var.zone_name
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "vnet_link" {
  for_each = { for vnet in var.virtual_network_links : vnet.name => vnet }

  name                  = each.value.name
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.zone.name
  virtual_network_id    = each.value.virtual_network_id
  registration_enabled  = false
  tags                  = var.tags
}
