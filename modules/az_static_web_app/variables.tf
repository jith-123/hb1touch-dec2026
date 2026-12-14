variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "swa_config" {
  description = "Static Web App configuration."
  type = object({
    name     = optional(string, null)
    location = optional(string, null)  # override if eastus not supported (use eastus2)
    # Gov: only Standard available; Free NOT available in Azure Government
    sku_tier = optional(string, "Standard")
    sku_size = optional(string, "Standard")
  })
  default = {}
}
