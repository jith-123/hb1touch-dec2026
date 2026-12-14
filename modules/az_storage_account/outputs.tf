output "storage_account_id" {
  description = "Resource ID of the Storage Account."
  value       = azurerm_storage_account.sa.id
}

output "storage_account_name" {
  description = "Name of the Storage Account."
  value       = azurerm_storage_account.sa.name
}

output "primary_blob_endpoint" {
  description = "Primary blob service endpoint."
  value       = azurerm_storage_account.sa.primary_blob_endpoint
}

output "primary_connection_string" {
  description = "Primary connection string (sensitive)."
  value       = azurerm_storage_account.sa.primary_connection_string
  sensitive   = true
}

output "container_ids" {
  description = "Map of container name → resource ID."
  value       = { for k, v in azurerm_storage_container.container : k => v.id }
}
