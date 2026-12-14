variable "resource_group_name" { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "front_door_config" {
  description = "Azure Front Door configuration."
  type = object({
    name     = optional(string, null)
    sku_name = optional(string, "Premium_AzureFrontDoor")  # Premium for Private Link origins

    endpoints = optional(list(object({
      name = string
    })), [])

    origin_groups = optional(list(object({
      name                          = string
      sample_size                   = optional(number, 4)
      successful_samples_required   = optional(number, 3)
      health_probe_path             = optional(string, "/health")
      health_probe_protocol         = optional(string, "Https")
      health_probe_interval_seconds = optional(number, 30)

      origins = optional(list(object({
        name               = string
        host_name          = string
        http_port          = optional(number, 80)
        https_port         = optional(number, 443)
        origin_host_header = optional(string, null)
        priority           = optional(number, 1)
        weight             = optional(number, 1000)
        private_link = optional(object({
          target_type            = string
          location               = string
          private_link_target_id = string
        }), null)
      })), [])
    })), [])

    routes = optional(list(object({
      name                = string
      endpoint_name       = string
      origin_group_name   = string
      origin_names        = list(string)
      supported_protocols = optional(list(string), ["Https"])
      patterns_to_match   = optional(list(string), ["/*"])
      forwarding_protocol = optional(string, "HttpsOnly")
      https_redirect_enabled = optional(bool, true)
      link_to_default_domain = optional(bool, true)
    })), [])
  })
  default = {}
}
