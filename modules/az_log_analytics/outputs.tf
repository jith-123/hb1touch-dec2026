output "workspace_id" {
  description = "Resource ID of the Log Analytics Workspace."
  value       = azurerm_log_analytics_workspace.law.id
}

output "workspace_name" {
  description = "Name of the Log Analytics Workspace."
  value       = azurerm_log_analytics_workspace.law.name
}

output "workspace_guid" {
  description = "Workspace GUID (used in diagnostic settings and agent configurations)."
  value       = azurerm_log_analytics_workspace.law.workspace_id
}

output "primary_shared_key" {
  description = "Primary shared key of the workspace (sensitive)."
  value       = azurerm_log_analytics_workspace.law.primary_shared_key
  sensitive   = true
}

output "app_insights_id" {
  description = "Resource ID of the Application Insights instance."
  value       = var.enable_app_insights ? azurerm_application_insights.appi[0].id : null
}

output "app_insights_connection_string" {
  description = "Application Insights connection string — write to KV, read by apps at runtime."
  value       = var.enable_app_insights ? azurerm_application_insights.appi[0].connection_string : null
  sensitive   = true
}

output "app_insights_instrumentation_key" {
  description = "Application Insights instrumentation key (legacy — prefer connection_string)."
  value       = var.enable_app_insights ? azurerm_application_insights.appi[0].instrumentation_key : null
  sensitive   = true
}
