###############################################################################
# az_container_apps — Container Apps Environment + Apps (dynamic)
#
# Gov Cloud: Azure Container Apps available in usgovvirginia.
#   Internal load balancer (VNet-integrated) = no public ingress — equivalent
#   to private endpoint for Container Apps.
#   Workload profiles: Consumption + Dedicated (Standard D4/D8) in Gov.
#
# Usage: Validation Engine — AI orchestration, four-gate validation.
###############################################################################

resource "azurerm_container_app_environment" "cae" {
  name                               = coalesce(var.aca_config.environment_name, "${var.project_name}-${var.environment}-cae")
  location                           = var.location
  resource_group_name                = var.resource_group_name
  log_analytics_workspace_id         = var.log_analytics_workspace_id
  infrastructure_resource_group_name = "${var.project_name}-${var.environment}-cae-infra-rg"

  # VNet integration — "internal" prevents public IP assignment (private equivalent)
  infrastructure_subnet_id           = var.infrastructure_subnet_id
  internal_load_balancer_enabled     = var.aca_config.internal_load_balancer_enabled

  dynamic "workload_profile" {
    for_each = var.aca_config.workload_profiles
    content {
      name                  = workload_profile.value.name
      workload_profile_type = workload_profile.value.type  # "Consumption" | "D4" | "D8"
      minimum_count         = workload_profile.value.minimum_count
      maximum_count         = workload_profile.value.maximum_count
    }
  }

  tags = var.tags

  lifecycle {
    # Azure returns maximum_count=0 for Consumption workload profiles (min/max are
    # meaningless for Consumption tier). Ignore to prevent perpetual diff.
    ignore_changes = [workload_profile]
  }
}

# ── Container Apps (dynamic) ──────────────────────────────────────────────────
resource "azurerm_container_app" "app" {
  for_each = { for app in var.aca_config.apps : app.name => app }

  name                         = each.value.name
  container_app_environment_id = azurerm_container_app_environment.cae.id
  resource_group_name          = var.resource_group_name
  revision_mode                = each.value.revision_mode  # "Single" | "Multiple"

  identity {
    type = "SystemAssigned"
  }

  # KV-backed secrets — one secret block per kv_secrets entry.
  # Container Apps secret references use the KV secret URI directly.
  # The app reads the value via the env var injected in the container block below.
  # Requires: System-assigned MI has "Key Vault Secrets User" RBAC on the KV.
  dynamic "secret" {
    for_each = { for s in each.value.kv_secrets : s.secret_name => s }
    content {
      name                = secret.value.secret_name
      key_vault_secret_id = "${trimsuffix(var.key_vault_uri, "/")}/secrets/${secret.value.secret_name}"
      identity            = "System"
    }
  }

  template {
    min_replicas = each.value.min_replicas
    max_replicas = each.value.max_replicas

    container {
      name   = each.value.name
      image  = each.value.image
      cpu    = each.value.cpu     # Gov-safe: 0.5 | 1.0 | 2.0 | 4.0
      memory = each.value.memory  # e.g. "1Gi" | "2Gi" | "4Gi" | "8Gi"

      # Global non-secret env vars (from env/<env>-app.tfvars, shared across all apps)
      dynamic "env" {
        for_each = var.global_app_env_vars
        content {
          name  = env.key
          value = env.value
        }
      }

      # Per-app static env vars (plain values or manual secret_name references)
      # These override global_app_env_vars if the same key is used.
      dynamic "env" {
        for_each = each.value.env_vars
        content {
          name        = env.value.name
          value       = lookup(env.value, "value", null)
          secret_name = lookup(env.value, "secret_name", null)
        }
      }

      # KV secret env vars — point each env var at the secret block above
      dynamic "env" {
        for_each = { for s in each.value.kv_secrets : s.env_key => s }
        content {
          name        = env.key
          secret_name = env.value.secret_name
        }
      }
    }
  }

  dynamic "ingress" {
    for_each = each.value.ingress != null ? [each.value.ingress] : []
    content {
      external_enabled = ingress.value.external_enabled  # false = internal only
      target_port      = ingress.value.target_port
      transport        = ingress.value.transport  # "http" | "http2" | "tcp"

      traffic_weight {
        latest_revision = true
        percentage      = 100
      }
    }
  }

  tags = var.tags

  lifecycle {
    # Image, registry, probes and CORS are managed by CI/CD pipeline / developer.
    # workload_profile_name and memory format drift back from Azure API — ignore.
    # Terraform must not revert these on apply.
    ignore_changes = [
      template[0].container[0].image,
      registry,
      template[0].container[0].liveness_probe,
      template[0].container[0].readiness_probe,
      template[0].container[0].startup_probe,
      ingress[0].cors,
      workload_profile_name,
      template[0].container[0].memory,
    ]
  }
}
