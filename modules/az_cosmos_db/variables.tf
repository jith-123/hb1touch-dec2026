variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "cosmos_config" {
  description = "Cosmos DB account configuration."
  type = object({
    name = optional(string, null)
    kind = optional(string, "GlobalDocumentDB")  # "GlobalDocumentDB" | "MongoDB"

    # Gov: Session and Eventual consistency available everywhere
    consistency_level       = optional(string, "Session")
    max_interval_in_seconds = optional(number, 5)
    max_staleness_prefix    = optional(number, 100)

    public_network_access_enabled     = optional(bool, false)
    is_virtual_network_filter_enabled = optional(bool, false)
    local_authentication_disabled     = optional(bool, false)  # false (default) = key auth enabled; true = Entra ID RBAC only (prod/UAT)
    zone_redundant                    = optional(bool, false)

    capabilities = optional(list(string), ["EnableServerless"])
    # Serverless: no throughput needed, great for dev/UAT
    # Remove "EnableServerless" and set throughput in prod for SLA

    secondary_locations = optional(list(object({
      location          = string
      failover_priority = number
      zone_redundant    = optional(bool, false)
    })), [])

    sql_databases = optional(list(object({
      name       = string
      serverless = optional(bool, true)
      throughput = optional(number, null)  # set when not serverless
      containers = optional(list(object({
        name                    = string
        partition_key_paths     = list(string)
        partition_key_version   = optional(number, null)
        serverless              = optional(bool, true)
        throughput              = optional(number, null)
      })), [])
    })), [])

    enable_lock = optional(bool, false)
  })
  default = {}
}
