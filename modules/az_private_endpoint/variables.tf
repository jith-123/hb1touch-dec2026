variable "name" {
  type        = string
  description = "Name for the private endpoint resource."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "subnet_id" {
  type        = string
  description = "Resource ID of the subnet to place the private endpoint NIC in (snet-private-endpoints)."
}

variable "resource_id" {
  type        = string
  description = "Resource ID of the Azure service to create the private endpoint for."
}

variable "subresource_name" {
  type        = string
  description = <<-EOT
    Sub-resource (group) name for the target service. Common values:
      Key Vault          : "vault"
      Storage Blob       : "blob"
      Storage Queue      : "queue"
      Azure SQL          : "sqlServer"
      Cosmos DB (SQL API): "Sql"
      Service Bus        : "namespace"
      Azure OpenAI       : "account"
      AI Search          : "searchService"
      Container Registry : "registry"
      Function / Web App : "sites"
      Document Intel     : "account"
  EOT
}

variable "private_dns_zone_id" {
  type        = string
  description = "Resource ID of the private DNS zone to register the endpoint in. Set null to skip DNS registration."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the private endpoint."
  default     = {}
}
