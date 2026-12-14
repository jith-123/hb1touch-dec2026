output "id" {
  value = azurerm_cognitive_account.docint.id
}
output "name" {
  value = azurerm_cognitive_account.docint.name
}
output "endpoint" {
  value = azurerm_cognitive_account.docint.endpoint
}
output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_cognitive_account.docint.identity[0].principal_id
}
