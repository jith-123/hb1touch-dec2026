output "foundry_id" {
  value = azurerm_cognitive_account.foundry.id
}
output "foundry_name" {
  value = azurerm_cognitive_account.foundry.name
}
output "foundry_endpoint" {
  value = azurerm_cognitive_account.foundry.endpoint
}
output "primary_access_key" {
  value     = azurerm_cognitive_account.foundry.primary_access_key
  sensitive = true
}
output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_cognitive_account.foundry.identity[0].principal_id
}
output "project_ids" {
  value = { for k, v in azurerm_cognitive_account_project.project : k => v.id }
}
output "project_principal_ids" {
  description = "Map of project name → managed identity principal ID."
  value       = { for k, v in azurerm_cognitive_account_project.project : k => v.identity[0].principal_id }
}
