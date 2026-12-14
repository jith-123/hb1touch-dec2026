###############################################################################
# az_nsg — Network Security Groups with dynamic rule sets
#
# Creates one NSG per entry in var.nsg_config.nsgs.
# Rules are defined inline per NSG and created via for_each — add/remove
# rules purely through tfvars with no HCL changes.
#
# Gov Cloud: azurerm_network_security_group available in all Gov regions.
###############################################################################

# ── Network Security Groups ───────────────────────────────────────────────────
resource "azurerm_network_security_group" "nsg" {
  for_each = { for nsg in var.nsg_config.nsgs : nsg.name => nsg }

  name                = "${var.project_name}-${var.environment}-${each.key}-nsg"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# ── NSG Rules (flattened for_each across all NSGs and their rules) ────────────
locals {
  # Flatten [nsg, rule] pairs into a single map keyed by "nsg_name/rule_name"
  nsg_rules = merge([
    for nsg in var.nsg_config.nsgs : {
      for rule in coalesce(nsg.rules, []) :
      "${nsg.name}/${rule.name}" => merge(rule, { nsg_name = nsg.name })
    }
  ]...)
}

resource "azurerm_network_security_rule" "rule" {
  for_each = local.nsg_rules

  name                        = each.value.name
  resource_group_name         = var.resource_group_name
network_security_group_name = azurerm_network_security_group.nsg[each.value.nsg_name].name

  priority  = each.value.priority
  direction = each.value.direction
  access    = each.value.access
  protocol  = each.value.protocol

  source_port_range  = lookup(each.value, "source_port_range", "*")
  source_port_ranges = lookup(each.value, "source_port_ranges", null)

  destination_port_range  = lookup(each.value, "destination_port_range", null)
  destination_port_ranges = lookup(each.value, "destination_port_ranges", null)

  source_address_prefix   = lookup(each.value, "source_address_prefix", null)
  source_address_prefixes = lookup(each.value, "source_address_prefixes", null)

  destination_address_prefix   = lookup(each.value, "destination_address_prefix", null)
  destination_address_prefixes = lookup(each.value, "destination_address_prefixes", null)
}
