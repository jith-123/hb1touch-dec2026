output "profile_id" {
  value = azurerm_cdn_frontdoor_profile.afd.id
}
output "profile_name" {
  value = azurerm_cdn_frontdoor_profile.afd.name
}
output "endpoint_hostnames" {
  description = "Map of endpoint name → hostname."
  value       = { for k, v in azurerm_cdn_frontdoor_endpoint.ep : k => v.host_name }
}
