output "zone_id" {
  description = "Resource ID of the private DNS zone."
  value       = azurerm_private_dns_zone.zone.id
}

output "zone_name" {
  description = "Name of the private DNS zone."
  value       = azurerm_private_dns_zone.zone.name
}
