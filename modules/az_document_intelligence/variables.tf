variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "doc_intelligence_config" {
  description = "Azure AI Document Intelligence configuration."
  type = object({
    name                  = optional(string, null)
    custom_subdomain_name = optional(string, null)
    sku_name              = optional(string, "S0")  # S0 — only SKU in Gov
    public_network_access_enabled = optional(bool, false)
    network_acls = optional(object({
      default_action = string
      ip_rules       = optional(list(string), [])
    }), null)
  })
  default = {}
}
