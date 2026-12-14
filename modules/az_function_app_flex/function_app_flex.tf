###############################################################################
# az_function_app_flex — Azure Functions (v4) on Flex Consumption (FC1)
#
# FC1 rules:
#   - One service plan per function app (Azure hard limit)
#   - Each app needs a dedicated blob container for deployment packages
#   - Subnet delegation: Microsoft.App/environments
#   - No VM quota needed — fully serverless
#   - Scale to zero — no cost when idle
#
# Gov Cloud: FC1 available in usgovvirginia.
###############################################################################

# One plan per function app — FC1 hard limit
resource "azurerm_service_plan" "asp" {
  for_each = { for f in var.function_config.function_apps : f.name => f }

  name                = "${each.key}-asp"
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = "Linux"
  sku_name            = "FC1"

  tags = var.tags
}

# One blob container per function app — FC1 stores deployment zip packages here
resource "azurerm_storage_container" "deploy" {
  for_each = { for f in var.function_config.function_apps : f.name => f }

  name                  = "${each.key}-deploy"
  storage_account_id    = var.storage_account_id
  container_access_type = "private"
}

resource "azurerm_function_app_flex_consumption" "func" {
  for_each = { for f in var.function_config.function_apps : f.name => f }

  name                          = each.value.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  service_plan_id               = azurerm_service_plan.asp[each.key].id
  https_only                    = true
  public_network_access_enabled = var.function_config.public_network_access_enabled

  # Blob container for deployment packages — accessed via system-assigned identity
  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${var.storage_account_blob_endpoint}${each.key}-deploy"
  storage_authentication_type = "SystemAssignedIdentity"

  # Runtime — python for Python 3.11+
  runtime_name    = "python"
  runtime_version = each.value.runtime_version

  maximum_instance_count = var.function_config.maximum_instance_count
  instance_memory_in_mb  = var.function_config.instance_memory_mb

  # Outbound VNet integration — egress routes through snet-func-flex
  virtual_network_subnet_id = var.vnet_integration_subnet_id

  identity {
    type = "SystemAssigned"
  }

  site_config {
    application_insights_connection_string = var.application_insights_connection_string != "" ? var.application_insights_connection_string : null
  }

  app_settings = merge(
    var.global_app_env_vars,
    each.value.app_settings,
    { for s in each.value.kv_secrets :
      s.env_key => "@Microsoft.KeyVault(SecretUri=${trimsuffix(var.key_vault_uri, "/")}/secrets/${s.secret_name}/)"
    }
  )

  depends_on = [azurerm_storage_container.deploy]

  tags = var.tags

  lifecycle {
    # Azure auto-adds 'hidden-link: /app-insights-resource-id' tag when App Insights is linked.
    # Ignore tags to prevent Terraform from stripping Azure-managed tags on every apply.
    ignore_changes = [tags]
  }
}
