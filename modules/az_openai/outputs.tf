output "openai_id" {
  description = "Resource ID of the Azure OpenAI Cognitive Account."
  value       = azurerm_cognitive_account.openai.id
}

output "openai_name" {
  description = "Name of the Azure OpenAI account."
  value       = azurerm_cognitive_account.openai.name
}

output "endpoint" {
  description = "Azure OpenAI Service endpoint URL."
  value       = azurerm_cognitive_account.openai.endpoint
}

output "primary_access_key" {
  description = "Azure OpenAI primary access key."
  value       = azurerm_cognitive_account.openai.primary_access_key
  sensitive   = true
}

output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_cognitive_account.openai.identity[0].principal_id
}

output "deployment_ids" {
  description = "Map of deployment name → resource ID."
  value       = { for k, v in azurerm_cognitive_deployment.deployment : k => v.id }
}
