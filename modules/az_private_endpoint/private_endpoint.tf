###############################################################################
# az_private_endpoint — Reusable Private Endpoint + DNS Zone Group
#
# One call per service. Handles:
#   - Private endpoint NIC in the target subnet
#   - Private service connection to the target resource
#   - DNS zone group (registers the NIC IP in the private DNS zone)
#
# Gov Cloud: Zone name is passed from the caller's dns_zones local — no
# changes needed here. The underlying resource is cloud-agnostic.
#
# Usage pattern (from main.tf):
#   module "pe_key_vault" {
#     source              = "./modules/az_private_endpoint"
#     name                = "${local.name_prefix}-kv-pe"
#     resource_group_name = local.resource_group_name
#     location            = var.location
#     subnet_id           = local.pe_subnet_id
#     resource_id         = module.key_vault[0].key_vault_id
#     subresource_name    = "vault"
#     private_dns_zone_id = module.dns_key_vault[0].zone_id
#     tags                = local.common_tags
#   }
###############################################################################

resource "azurerm_private_endpoint" "pe" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.name}-psc"
    private_connection_resource_id = var.resource_id
    subresource_names              = [var.subresource_name]
    is_manual_connection           = false
  }

  # Register the PE NIC IP into the private DNS zone so name resolution works
  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_id != null ? [1] : []
    content {
      name                 = "default"
      private_dns_zone_ids = [var.private_dns_zone_id]
    }
  }
}
