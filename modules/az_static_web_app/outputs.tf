output "swa_id" {
  value = azurerm_static_web_app.swa.id
}
output "swa_name" {
  value = azurerm_static_web_app.swa.name
}
output "default_hostname" {
  value = azurerm_static_web_app.swa.default_host_name
}
output "api_key" {
  description = "Deployment API key (used by Azure DevOps pipeline)."
  value       = azurerm_static_web_app.swa.api_key
  sensitive   = true
}
