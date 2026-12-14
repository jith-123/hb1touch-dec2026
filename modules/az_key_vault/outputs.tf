output "key_vault_id" {
  description = "Resource ID of the Key Vault."
  value       = azurerm_key_vault.kv.id
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = azurerm_key_vault.kv.name
}

output "key_vault_uri" {
  description = "URI of the Key Vault (https://<name>.vault.azure.net)."
  value       = azurerm_key_vault.kv.vault_uri
}

output "principal_id" {
  description = "Principal ID — null for Key Vault (no managed identity on the vault itself)."
  value       = null
}
