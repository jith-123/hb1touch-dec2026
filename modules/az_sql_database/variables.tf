variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "project_name"        { type = string }
variable "environment"         { type = string }
variable "tags" {
  type    = map(string)
  default = {}
}

variable "sql_config" {
  description = "Azure SQL Server + Database configuration."
  type = object({
    server_name                   = optional(string, null)
    server_version                = optional(string, "12.0")
    public_network_access_enabled = optional(bool, false)

    # ── Auth mode toggle ──────────────────────────────────────────────────────
    # false (default): SQL auth ON — random password generated, stored in KV.
    #                  Apps connect with password-based connection string.
    # true:            Entra ID-only — no SQL logins. Apps use Managed Identity.
    #                  Requires post-deploy: CREATE USER [mi] FROM EXTERNAL PROVIDER
    enable_ad_auth_only = optional(bool, false)

    # SQL admin login name — used only when enable_ad_auth_only = false
    admin_login = optional(string, "sqladmin")

    # Entra ID admin — always set regardless of auth mode.
    # This group gets server-level admin access (DBA team).
    aad_admin = object({
      login_username = string  # Display name of AAD user or group
      object_id      = string  # Object ID of AAD user or group
    })

    databases = optional(list(object({
      name           = string
      # Gov-available SKUs: GP_S_Gen5_2 (serverless), GP_Gen5_4, BC_Gen5_4
      sku_name       = optional(string, "GP_S_Gen5_2")
      collation      = optional(string, "SQL_Latin1_General_CP1_CI_AS")
      max_size_gb    = optional(number, 32)
      zone_redundant = optional(bool, false)
      retention_days = optional(number, 7)
      # -1 = never auto-pause; 60 = pause after 60 min idle (serverless only)
      auto_pause_delay_in_minutes = optional(number, 60)
      # Serverless only: minimum vCores when not paused (0.5 is minimum for GP_S_Gen5_2)
      min_capacity                = optional(number, 0.5)
    })), [])

    enable_lock = optional(bool, false)
  })
}
