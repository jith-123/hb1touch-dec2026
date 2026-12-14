output "apim_id" {
  value = azurerm_api_management.apim.id
}
output "apim_name" {
  value = azurerm_api_management.apim.name
}
output "gateway_url" {
  description = "APIM gateway URL (internal VNet only if virtual_network_type = Internal)."
  value       = azurerm_api_management.apim.gateway_url
}
output "portal_url" {
  value = azurerm_api_management.apim.portal_url
}
output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_api_management.apim.identity[0].principal_id
}
