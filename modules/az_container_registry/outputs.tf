output "acr_id" {
  description = "Resource ID of the Container Registry."
  value       = azurerm_container_registry.acr.id
}

output "acr_name" {
  description = "Name of the Container Registry."
  value       = azurerm_container_registry.acr.name
}

output "login_server" {
  description = "Login server URL (e.g. <name>.azurecr.io)."
  value       = azurerm_container_registry.acr.login_server
}

output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_container_registry.acr.identity[0].principal_id
}
