###############################################################################
# az_vnet — Virtual Network, Subnets, NSG/RT Associations
#
# Design decisions:
#   - All subnets are created via for_each so adding/removing subnets in
#     vnet_config.subnets requires only a tfvars change — no HCL edit needed.
#   - NSG and Route Table associations are conditional per-subnet (nsg_id /
#     route_table_id = null means no association for that subnet).
#   - Delegations are dynamic — zero or many per subnet, fully driven by vars.
#   - DDoS Protection Plan attachment is optional (null = disabled).
#   - Resource name auto-generated from project/env convention when not set.
#
# Gov Cloud: azurerm_virtual_network available in all Azure Government regions.
###############################################################################

# ── Virtual Network ───────────────────────────────────────────────────────────
resource "azurerm_virtual_network" "vnet" {
  name                = coalesce(var.vnet_config.name, "${var.project_name}-${var.environment}-vnet")
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.vnet_config.address_space
  dns_servers         = var.vnet_config.dns_servers

  dynamic "ddos_protection_plan" {
    for_each = var.vnet_config.ddos_protection_plan != null ? [var.vnet_config.ddos_protection_plan] : []
    content {
      id     = ddos_protection_plan.value.id
      enable = ddos_protection_plan.value.enable
    }
  }

  tags = var.tags
}

# ── Subnets (dynamic — driven entirely by var.vnet_config.subnets) ────────────
resource "azurerm_subnet" "subnet" {
  for_each = { for s in var.vnet_config.subnets : s.name => s }

  name                 = each.value.name
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = each.value.address_prefixes

  service_endpoints                             = each.value.service_endpoints
  private_endpoint_network_policies             = each.value.private_endpoint_network_policies
  private_link_service_network_policies_enabled = each.value.private_link_service_network_policies_enabled

  dynamic "delegation" {
    for_each = each.value.delegations
    content {
      name = delegation.value.name
      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }
}

# ── NSG Associations (conditional — only for subnets with nsg_id set) ─────────
resource "azurerm_subnet_network_security_group_association" "nsg_assoc" {
  for_each = {
    for s in var.vnet_config.subnets : s.name => s
    if s.nsg_id != null
  }

  subnet_id                 = azurerm_subnet.subnet[each.key].id
  network_security_group_id = each.value.nsg_id
}

# ── Route Table Associations (conditional — only for subnets with rt set) ─────
resource "azurerm_subnet_route_table_association" "rt_assoc" {
  for_each = {
    for s in var.vnet_config.subnets : s.name => s
    if s.route_table_id != null
  }

  subnet_id      = azurerm_subnet.subnet[each.key].id
  route_table_id = each.value.route_table_id
}
