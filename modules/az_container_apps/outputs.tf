output "environment_id" {
  value = azurerm_container_app_environment.cae.id
}
output "environment_default_domain" {
  value = azurerm_container_app_environment.cae.default_domain
}
output "environment_static_ip" {
  description = "Static IP of the internal load balancer (for DNS A record)."
  value       = azurerm_container_app_environment.cae.static_ip_address
}
output "app_principal_ids" {
  description = "Map of app name → system-assigned managed identity principal ID."
  value       = { for k, v in azurerm_container_app.app : k => v.identity[0].principal_id }
}
output "app_fqdns" {
  description = "Map of app name → FQDN."
  value       = { for k, v in azurerm_container_app.app : k => v.ingress[0].fqdn if length(v.ingress) > 0 }
}
