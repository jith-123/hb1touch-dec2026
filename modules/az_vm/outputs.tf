output "vm_id" {
  description = "Resource ID of the agent VM."
  value       = azurerm_linux_virtual_machine.agent.id
}

output "principal_id" {
  description = "System-assigned managed identity principal ID — used for RBAC assignments in roles.tf."
  value       = azurerm_linux_virtual_machine.agent.identity[0].principal_id
}

output "private_ip" {
  description = "Private IP address of the agent VM (snet-agents)."
  value       = azurerm_network_interface.agent.private_ip_address
}

output "vm_name" {
  description = "Name of the agent VM — used with az vm run-command for shell access."
  value       = azurerm_linux_virtual_machine.agent.name
}
