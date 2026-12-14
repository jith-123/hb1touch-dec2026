variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" { 
    type = map(string) 
    default = {} 
}

variable "service_bus_config" {
  description = "Service Bus Namespace configuration."
  type = object({
    name = optional(string, null)
    # Premium required for private endpoints — always use Premium in UAT/Prod
    sku      = optional(string, "Premium")
    capacity = optional(number, 1)  # 1|2|4|8 messaging units (Premium only)
    premium_messaging_partitions = optional(number, 1)  # 1|2|4

    local_auth_enabled            = optional(bool, false)  # Entra ID only
    public_network_access_enabled = optional(bool, false)

    queues = optional(list(object({
      name                                 = string
      max_delivery_count                   = optional(number, 10)
      lock_duration                        = optional(string, "PT1M")
      default_message_ttl                  = optional(string, "P14D")
      dead_lettering_on_message_expiration = optional(bool, true)
      requires_session                     = optional(bool, false)
    })), [])

    topics = optional(list(object({
      name                = string
      default_message_ttl = optional(string, "P14D")
      subscriptions = optional(list(object({
        name               = string
        max_delivery_count = optional(number, 10)
        lock_duration      = optional(string, "PT1M")
      })), [])
    })), [])
  })
  default = {}
}
