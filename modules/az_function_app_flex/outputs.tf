output "function_app_ids" {
  value = { for k, v in azurerm_function_app_flex_consumption.func : k => v.id }
}
output "function_app_hostnames" {
  value = { for k, v in azurerm_function_app_flex_consumption.func : k => v.default_hostname }
}
output "principal_ids" {
  description = "Map of function app name → system-assigned managed identity principal ID."
  value       = { for k, v in azurerm_function_app_flex_consumption.func : k => v.identity[0].principal_id }
}
