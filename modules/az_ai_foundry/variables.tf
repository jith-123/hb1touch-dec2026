variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "foundry_config" {
  description = "Microsoft AI Foundry (AIServices) configuration."
  type = object({
    name                          = optional(string, null)
    custom_subdomain_name         = optional(string, null)  # must be globally unique
    sku_name                      = optional(string, "S0")
    public_network_access_enabled = optional(bool, true)

    projects = optional(list(object({
      name         = string
      display_name = optional(string, null)
      description  = optional(string, null)
    })), [])
  })
  default = {}
}
