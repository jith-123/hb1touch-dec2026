variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "subnet_id" {
  type        = string
  description = "Subnet ID for the agent VM NIC (snet-agents)."
}

variable "key_vault_id" {
  type        = string
  description = "Key Vault resource ID — SSH private key stored here on creation."
}

variable "kv_name" {
  type        = string
  description = "Key Vault name — used in install script to retrieve the ADO PAT at runtime."
}

variable "vm_config" {
  description = "Self-hosted Azure DevOps agent VM configuration."
  type        = any
  default     = null
}
