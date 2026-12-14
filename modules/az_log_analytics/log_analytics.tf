###############################################################################
# az_log_analytics — Log Analytics Workspace + Application Insights
#
# Gov Cloud: PerGB2018 SKU available in all Azure Government regions.
# App Insights: workspace-based (classic is deprecated). Linked to LAW so
# all telemetry (requests, exceptions, traces) lands in the same workspace.
# One App Insights per env — shared by Container Apps, Function Apps, App Service.
###############################################################################

resource "azurerm_log_analytics_workspace" "law" {
  name                = coalesce(var.log_analytics_config.name, "${var.project_name}-${var.environment}-law")
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.log_analytics_config.sku
  retention_in_days   = var.log_analytics_config.retention_in_days
  tags                = var.tags
}

# Workspace-based Application Insights — all apps send telemetry here.
# Apps use APPLICATIONINSIGHTS_CONNECTION_STRING env var (not instrumentation key).
# Connection string written to KV by main.tf → apps read from KV at runtime.
resource "azurerm_application_insights" "appi" {
  count               = var.enable_app_insights ? 1 : 0
  name                = coalesce(var.log_analytics_config.app_insights_name, "${var.project_name}-${var.environment}-appi")
  location            = var.location
  resource_group_name = var.resource_group_name
  workspace_id        = azurerm_log_analytics_workspace.law.id
  application_type    = "web"
  tags                = var.tags
}
