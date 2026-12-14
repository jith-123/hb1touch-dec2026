variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "project_name" {
  type        = string
  description = "Short project identifier used in resource names."
}

variable "environment" {
  type        = string
  description = "Deployment environment: dev | uat | prod."
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the Log Analytics Workspace."
  default     = {}
}

variable "log_analytics_config" {
  description = "Log Analytics Workspace configuration."
  type = object({
    name               = optional(string, null)
    sku                = optional(string, "PerGB2018")  # available in Gov
    retention_in_days  = optional(number, 30)
    app_insights_name  = optional(string, null)         # defaults to <project>-<env>-appi
  })
  default = {}
}

variable "enable_app_insights" {
  type        = bool
  description = "Whether to create Application Insights linked to this Log Analytics Workspace."
  default     = true
}
