###############################################################################
# az_api_management — Azure API Management
#
# Gov Cloud: Developer / Standard / Premium SKUs available in usgovvirginia.
#   Premium required for: VNet injection (internal mode = no public endpoint).
#   internal_load_balancer = true routes all traffic through VNet.
#   Managed Identity used to fetch certs/secrets from Key Vault.
#
# Usage: Client Tier — API gateway, identity, rate limiting, policy enforcement.
#
# stv2 platform note: VNet injection (External/Internal) requires a Standard
# SKU static Public IP — must be in same region and resource group.
###############################################################################

# Public IP — required for stv2 VNet injection (External or Internal mode).
# Not created for None mode (APIM manages its own public IP in that case).
resource "azurerm_public_ip" "apim" {
  count               = var.apim_config.virtual_network_type != "None" ? 1 : 0
  name                = "${coalesce(var.apim_config.name, "${var.project_name}-${var.environment}-apim")}-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"  # stv2 requires Standard SKU
  domain_name_label   = coalesce(var.apim_config.name, "${var.project_name}-${var.environment}-apim")

  tags = var.tags
}

resource "azurerm_api_management" "apim" {
  name                = coalesce(var.apim_config.name, "${var.project_name}-${var.environment}-apim")
  location            = var.location
  resource_group_name = var.resource_group_name
  publisher_name      = var.apim_config.publisher_name
  publisher_email     = var.apim_config.publisher_email

  # Premium required for internal VNet mode (private, no public IP)
  sku_name = var.apim_config.sku_name  # e.g. "Premium_1"

  # "Internal" = entirely private within VNet (no public endpoint)
  # "External" = public IP + VNet access (use for dev only)
  virtual_network_type = var.apim_config.virtual_network_type

  dynamic "virtual_network_configuration" {
    for_each = var.apim_config.virtual_network_type != "None" ? [1] : []
    content {
      subnet_id = var.apim_subnet_id
    }
  }

  # stv2: public IP required for VNet-injected APIM
  public_ip_address_id = var.apim_config.virtual_network_type != "None" ? azurerm_public_ip.apim[0].id : null

  identity {
    type = "SystemAssigned"
  }

  # Enable client certificate validation (optional)
  client_certificate_enabled = var.apim_config.client_certificate_enabled

  tags = var.tags
}

# ── App Insights Logger ───────────────────────────────────────────────────────
# Links APIM to Application Insights — enables request/response logging,
# failed request tracking, and latency metrics visible in App Insights.
resource "azurerm_api_management_logger" "appinsights" {
  count               = var.app_insights_instrumentation_key != "" ? 1 : 0
  name                = "appinsights-logger"
  api_management_name = azurerm_api_management.apim.name
  resource_group_name = var.resource_group_name

  application_insights {
    instrumentation_key = var.app_insights_instrumentation_key
  }
}

# ── Gateway Diagnostic ────────────────────────────────────────────────────────
# Enables logging at the APIM gateway level — all API calls logged to App Insights.
resource "azurerm_api_management_diagnostic" "appinsights" {
  count                    = var.app_insights_instrumentation_key != "" ? 1 : 0
  identifier               = "applicationinsights"
  api_management_name      = azurerm_api_management.apim.name
  resource_group_name      = var.resource_group_name
  api_management_logger_id = azurerm_api_management_logger.appinsights[0].id

  sampling_percentage       = 100   # log all requests — reduce in prod if volume is high
  always_log_errors         = true
  log_client_ip             = true
  verbosity                 = "information"
}
