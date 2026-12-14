output "id" {
  description = "Resource ID of the private endpoint."
  value       = azurerm_private_endpoint.pe.id
}

output "name" {
  description = "Name of the private endpoint."
  value       = azurerm_private_endpoint.pe.name
}

output "private_ip_address" {
  description = "Private IP address assigned to the endpoint NIC."
  value       = azurerm_private_endpoint.pe.private_service_connection[0].private_ip_address
}
