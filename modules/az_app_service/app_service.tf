###############################################################################
# az_app_service — App Service Plan + Linux Web Apps (container or code)
#
# Gov Cloud: Linux App Service available in usgovvirginia + usgovtexas.
#   P1v3 / P2v3 SKUs available in Gov (recommended for production).
#   B1/B2/B3 available for dev/test.
#
# Usage: BE API hosting — one shared plan, multiple web apps (dynamic).
#   Each web app gets its own System-Assigned Managed Identity.
#   KV secrets injected as @Microsoft.KeyVault(...) app settings.
#   ACR image pull via AcrPull role on the web app's MI (no admin credentials).
#
# Outbound: VNet integration routes egress through snet-app.
#   Subnet delegation required: Microsoft.Web/serverFarms
# Inbound: public (dev) or private endpoint on snet-private-endpoints (UAT/Prod).
###############################################################################

# One shared App Service Plan — all web apps in this module share it.
# Add a second plan module call if isolation is needed.
resource "azurerm_service_plan" "asp" {
  name                = coalesce(var.app_service_config.plan_name, "${var.project_name}-${var.environment}-web-svc-plan")
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = "Linux"
  sku_name            = var.app_service_config.plan_sku  # B1 dev | P1v3 prod

  tags = var.tags
}

# ── Linux Web Apps (dynamic) ──────────────────────────────────────────────────
resource "azurerm_linux_web_app" "app" {
  for_each = { for app in var.app_service_config.web_apps : app.name => app }

  name                          = each.value.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  service_plan_id               = azurerm_service_plan.asp.id
  https_only                    = true
  public_network_access_enabled = var.app_service_config.public_network_access_enabled

  # Outbound VNet integration — egress routed through snet-app to reach
  # private endpoints of KV, SQL, Cosmos, Service Bus without public IP.
  virtual_network_subnet_id = var.vnet_integration_subnet_id

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on                             = var.app_service_config.plan_sku != "F1"  # Free tier doesn't support always_on
    health_check_path                     = each.value.health_check_path             # e.g. "/health"
    health_check_eviction_time_in_min     = each.value.health_check_path != null ? 2 : null  # required when health_check_path is set
    container_registry_use_managed_identity = true  # ACR pull via MI — no admin credentials

    # Container image (ACR or Docker Hub) — set when deploying containerized API.
    # Leave docker_image_name null to use code-based deployment instead.
    dynamic "application_stack" {
      for_each = each.value.docker_image_name != null ? [1] : []
      content {
        docker_image_name        = each.value.docker_image_name         # "myapp:latest"
        docker_registry_url      = each.value.docker_registry_url       # "https://rpmdevacr.azurecr.io"
        docker_registry_username = null                                  # MI-based pull — no credentials
        docker_registry_password = null
      }
    }

    # .NET code-based deployment (no container)
    dynamic "application_stack" {
      for_each = each.value.docker_image_name == null && each.value.dotnet_version != null ? [1] : []
      content {
        dotnet_version = each.value.dotnet_version  # "8.0" | "9.0"
      }
    }
  }

  # App settings: global non-secret vars + per-app settings + KV secret references + App Insights
  app_settings = merge(
    var.global_app_env_vars,
    each.value.app_settings,
    { for s in each.value.kv_secrets :
      s.env_key => "@Microsoft.KeyVault(SecretUri=${trimsuffix(var.key_vault_uri, "/")}/secrets/${s.secret_name}/)"
    },
    var.app_insights_connection_string != "" ? {
      APPLICATIONINSIGHTS_CONNECTION_STRING = var.app_insights_connection_string
      ApplicationInsightsAgent_EXTENSION_VERSION = "~3"
    } : {}
  )

  tags = var.tags

  lifecycle {
    # Container image is managed by CI/CD pipeline — Terraform must not revert it.
    ignore_changes = [
      site_config[0].application_stack,
      site_config[0].cors,                            # managed outside Terraform
      logs,                                           # Azure auto-populates; Terraform sees drift
      tags["hidden-link: /app-insights-resource-id"], # Azure auto-tag — not Terraform-managed
    ]
  }
}
