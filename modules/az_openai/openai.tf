###############################################################################
# az_openai — Azure OpenAI Service + Model Deployments
#
# Gov Cloud notes:
#   Region       : usgovvirginia (only Gov region with OpenAI as of 2024)
#   SKU          : S0 — the only available tier in both Public and Gov
#   Model support: GPT-4o, GPT-4o-mini, text-embedding-ada-002 available in Gov
#                  (model versions in Gov may lag public by 1–2 quarters)
#                  Reference: learn.microsoft.com/azure/ai-services/openai/concepts/models
#   Private EP   : Supported in Gov — use snet-ai / snet-private-endpoints
#
# Design:
#   - System-assigned managed identity (no API keys needed when RBAC is used)
#   - Model deployments are fully dynamic via var.openai_config.deployments
#   - Network ACLs optional — leave null for dev, set Deny default for prod
###############################################################################

resource "azurerm_cognitive_account" "openai" {
  name                = coalesce(var.openai_config.name, "${var.project_name}-${var.environment}-oai")
  location            = var.location
  resource_group_name = var.resource_group_name
  kind                = "OpenAI"
  sku_name            = var.openai_config.sku_name  # S0 — available in Gov

  custom_subdomain_name               = coalesce(var.openai_config.custom_subdomain_name, "${var.project_name}-${var.environment}-oai")
  public_network_access_enabled       = var.openai_config.public_network_access_enabled
  outbound_network_access_restricted  = var.openai_config.outbound_network_access_restricted

  identity {
    type = "SystemAssigned"
  }

  dynamic "network_acls" {
    for_each = var.openai_config.network_acls != null ? [var.openai_config.network_acls] : []
    content {
      default_action = network_acls.value.default_action
      ip_rules       = network_acls.value.ip_rules

      dynamic "virtual_network_rules" {
        for_each = coalesce(network_acls.value.virtual_network_rules, [])
        content {
          subnet_id = virtual_network_rules.value.subnet_id
        }
      }
    }
  }

  tags = var.tags
}

# ── Model Deployments (dynamic — driven entirely by var.openai_config.deployments) ──
resource "azurerm_cognitive_deployment" "deployment" {
  for_each = { for d in var.openai_config.deployments : d.name => d }

  name                 = each.value.name
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = each.value.model_name    # e.g. "gpt-4o", "text-embedding-ada-002"
    version = each.value.model_version # Gov-available version — verify before deploy
  }

  sku {
    name     = each.value.sku_name  # "Standard" | "GlobalStandard"
    capacity = each.value.capacity  # TPM in thousands (10 = 10K TPM)
  }
}
