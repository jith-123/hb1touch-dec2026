output "nsg_ids" {
  description = "Map of NSG name → resource ID."
  value       = { for k, v in azurerm_network_security_group.nsg : k => v.id }
}

output "nsg_names" {
  description = "Map of NSG key → deployed NSG name."
  value       = { for k, v in azurerm_network_security_group.nsg : k => v.name }
}

output "nsgs" {
  description = "Full NSG objects."
  value       = azurerm_network_security_group.nsg
}
