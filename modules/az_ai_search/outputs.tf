output "ai_search_id" {
  description = "Resource ID of the Azure AI Search service."
  value       = azurerm_search_service.srch.id
}

output "ai_search_name" {
  description = "Name of the Azure AI Search service."
  value       = azurerm_search_service.srch.name
}

output "endpoint" {
  description = "Azure AI Search endpoint URL (https://<name>.search.windows.net)."
  value       = "https://${azurerm_search_service.srch.name}.search.windows.net"
}

output "primary_key" {
  description = "AI Search primary admin key (full read/write access)."
  value       = azurerm_search_service.srch.primary_key
  sensitive   = true
}

output "secondary_key" {
  description = "AI Search secondary key (used as read-only query key for apps)."
  value       = azurerm_search_service.srch.secondary_key
  sensitive   = true
}

output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_search_service.srch.identity[0].principal_id
}
