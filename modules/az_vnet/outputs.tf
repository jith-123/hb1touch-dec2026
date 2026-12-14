###############################################################################
# az_vnet — Outputs
###############################################################################

output "vnet_id" {
  description = "Resource ID of the Virtual Network."
  value       = azurerm_virtual_network.vnet.id
}

output "vnet_name" {
  description = "Name of the Virtual Network."
  value       = azurerm_virtual_network.vnet.name
}

output "vnet_address_space" {
  description = "Address space of the Virtual Network."
  value       = azurerm_virtual_network.vnet.address_space
}

output "subnet_ids" {
  description = "Map of subnet name → subnet resource ID."
  value       = { for k, v in azurerm_subnet.subnet : k => v.id }
}

output "subnet_address_prefixes" {
  description = "Map of subnet name → address prefixes list."
  value       = { for k, v in azurerm_subnet.subnet : k => v.address_prefixes }
}

output "subnets" {
  description = "Full subnet objects — useful for feeding nsg_id / route_table_id into downstream modules."
  value       = azurerm_subnet.subnet
}
