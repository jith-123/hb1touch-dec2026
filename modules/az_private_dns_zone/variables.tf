variable "resource_group_name" {
  type        = string
  description = "Name of the resource group to deploy into."
}

variable "zone_name" {
  type        = string
  description = <<-EOT
    The private DNS zone name to create.
    Public cloud  : e.g. privatelink.vaultcore.azure.net
    Gov cloud     : e.g. privatelink.vaultcore.usgovcloudapi.net
    Caller is responsible for passing the correct name per azure_environment.
  EOT
}

variable "virtual_network_links" {
  description = "One or more VNets to link to this DNS zone."
  type = list(object({
    name               = string
    virtual_network_id = string
  }))
  default = []
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the DNS zone and VNet links."
  default     = {}
}
