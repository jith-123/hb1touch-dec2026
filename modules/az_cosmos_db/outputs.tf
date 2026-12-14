output "cosmos_account_id" {
  value = azurerm_cosmosdb_account.cosmos.id
}
output "cosmos_account_name" {
  value = azurerm_cosmosdb_account.cosmos.name
}
output "endpoint" {
  value = azurerm_cosmosdb_account.cosmos.endpoint
}
output "primary_key" {
  description = "Cosmos DB primary master key."
  value       = azurerm_cosmosdb_account.cosmos.primary_key
  sensitive   = true
}
output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_cosmosdb_account.cosmos.identity[0].principal_id
}
output "sql_database_ids" {
  value = { for k, v in azurerm_cosmosdb_sql_database.sql_db : k => v.id }
}
