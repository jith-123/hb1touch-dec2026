output "namespace_id" {
  value = azurerm_servicebus_namespace.ns.id
}
output "namespace_name" {
  value = azurerm_servicebus_namespace.ns.name
}
output "namespace_fqdn" {
  description = "Fully-qualified namespace hostname (for app_env_vars)."
  value       = "${azurerm_servicebus_namespace.ns.name}.servicebus.windows.net"
}
output "primary_connection_string" {
  description = "Primary connection string for the Service Bus namespace."
  value       = azurerm_servicebus_namespace.ns.default_primary_connection_string
  sensitive   = true
}
output "principal_id" {
  description = "System-assigned managed identity principal ID."
  value       = azurerm_servicebus_namespace.ns.identity[0].principal_id
}
output "queue_ids" {
  value = { for k, v in azurerm_servicebus_queue.queue : k => v.id }
}
output "topic_ids" {
  value = { for k, v in azurerm_servicebus_topic.topic : k => v.id }
}
