###############################################################################
# Root Outputs
###############################################################################

# ── Resource Group ─────────────────────────────────────────────────────────────
output "resource_group_name" {
  description = "Name of the resource group."
  value       = try(module.resource_group[0].name, var.resource_group_name)
}

output "resource_group_id" {
  description = "Resource ID of the resource group."
  value       = try(module.resource_group[0].id, null)
}

# ── Networking ────────────────────────────────────────────────────────────────
output "vnet_id" {
  description = "Resource ID of the Virtual Network."
  value       = try(module.vnet[0].vnet_id, null)
}

output "vnet_name" {
  description = "Name of the Virtual Network."
  value       = try(module.vnet[0].vnet_name, null)
}

output "subnet_ids" {
  description = "Map of subnet name → subnet resource ID."
  value       = try(module.vnet[0].subnet_ids, {})
}

output "nsg_ids" {
  description = "Map of NSG name → resource ID."
  value       = try(module.nsg[0].nsg_ids, {})
}

# ── Observability ─────────────────────────────────────────────────────────────
output "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics Workspace."
  value       = try(module.log_analytics[0].workspace_id, null)
}

output "log_analytics_workspace_key" {
  description = "Primary shared key for the Log Analytics Workspace."
  value       = try(module.log_analytics[0].primary_shared_key, null)
  sensitive   = true
}

# ── Key Vault ─────────────────────────────────────────────────────────────────
output "key_vault_id" {
  description = "Resource ID of the Key Vault."
  value       = try(module.key_vault[0].key_vault_id, null)
}

output "key_vault_uri" {
  description = "URI of the Key Vault."
  value       = try(module.key_vault[0].key_vault_uri, null)
}

# ── Storage ───────────────────────────────────────────────────────────────────
output "storage_account_id" {
  description = "Resource ID of the Storage Account."
  value       = try(module.storage_account[0].storage_account_id, null)
}

output "storage_account_name" {
  description = "Name of the Storage Account."
  value       = try(module.storage_account[0].storage_account_name, null)
}

# ── Container Registry ────────────────────────────────────────────────────────
output "acr_id" {
  description = "Resource ID of the Container Registry."
  value       = try(module.container_registry[0].acr_id, null)
}

output "acr_login_server" {
  description = "Login server URL of the Container Registry."
  value       = try(module.container_registry[0].login_server, null)
}

# ── AI Workloads ──────────────────────────────────────────────────────────────
output "openai_id" {
  description = "Resource ID of the Azure OpenAI account."
  value       = try(module.openai[0].openai_id, null)
}

output "openai_endpoint" {
  description = "Azure OpenAI Service endpoint URL."
  value       = try(module.openai[0].endpoint, null)
}

output "openai_principal_id" {
  description = "System-assigned managed identity principal ID for Azure OpenAI."
  value       = try(module.openai[0].principal_id, null)
}

output "ai_search_id" {
  description = "Resource ID of the Azure AI Search service."
  value       = try(module.ai_search[0].ai_search_id, null)
}

output "ai_search_endpoint" {
  description = "Azure AI Search endpoint URL."
  value       = try(module.ai_search[0].endpoint, null)
}


