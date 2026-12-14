###############################################################################
# az_resource_group — Resource Group
###############################################################################

resource "azurerm_resource_group" "rg" {
  name     = var.name
  location = var.location
  tags     = var.tags
}
