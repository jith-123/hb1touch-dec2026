variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}
variable "apim_subnet_id" {
  type        = string
  default     = null
  description = "Subnet ID for APIM VNet injection (Premium only)."
}

variable "app_insights_instrumentation_key" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Application Insights instrumentation key. When set, creates an APIM logger and gateway diagnostic."
}

variable "apim_config" {
  description = "API Management configuration."
  type = object({
    name            = optional(string, null)
    publisher_name  = string
    publisher_email = string

    # Standard_1 : public-facing, ~$300/mo — no VNet injection, browser calls directly
    # Premium_1  : internal VNet mode, ~$2,800/mo — needed ONLY if APIM must be VNet-injected
    # Developer_1 : no SLA, dev/test only, ~$50/mo
    sku_name = optional(string, "Standard_1")

    # "None"     → Standard/Developer SKU — APIM has public IP, no VNet injection
    # "External" → Premium only — public IP + VNet access
    # "Internal" → Premium only — VNet-only, no public IP
    virtual_network_type = optional(string, "None")

    client_certificate_enabled = optional(bool, false)
  })
}
