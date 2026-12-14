output "app_service_plan_id" {
  description = "Resource ID of the App Service Plan."
  value       = azurerm_service_plan.asp.id
}

output "web_app_ids" {
  description = "Map of web app name → resource ID."
  value       = { for k, v in azurerm_linux_web_app.app : k => v.id }
}

output "web_app_hostnames" {
  description = "Map of web app name → default hostname."
  value       = { for k, v in azurerm_linux_web_app.app : k => v.default_hostname }
}

output "web_app_principal_ids" {
  description = "Map of web app name → System-Assigned MI principal ID (for role assignments)."
  value       = { for k, v in azurerm_linux_web_app.app : k => v.identity[0].principal_id }
}
