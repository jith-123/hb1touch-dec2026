output "sql_server_id" {
  description = "Resource ID of the SQL Server."
  value       = azurerm_mssql_server.sql_srv.id
}

output "sql_server_name" {
  description = "FQDN-prefix name of the SQL Server."
  value       = azurerm_mssql_server.sql_srv.name
}

output "sql_server_fqdn" {
  description = "Fully qualified domain name of the SQL Server."
  value       = azurerm_mssql_server.sql_srv.fully_qualified_domain_name
}

output "principal_id" {
  description = "System-assigned managed identity principal ID of the SQL Server."
  value       = azurerm_mssql_server.sql_srv.identity[0].principal_id
}

# Required by main.tf — used to write azurerm_key_vault_secret.sql_admin_password
# and build the SQL connection string secret. Value is sensitive and never printed.
# Password lives in Terraform state (encrypted); this is the standard pattern for
# generated credentials passed between modules.
output "admin_password" {
  description = "Generated SQL admin password. Null when enable_ad_auth_only = true."
  value       = length(random_password.sql_admin) > 0 ? random_password.sql_admin[0].result : null
  sensitive   = true
}

output "database_ids" {
  description = "Map of database name → resource ID."
  value       = { for k, v in azurerm_mssql_database.db : k => v.id }
}
