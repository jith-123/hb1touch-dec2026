###############################################################################
# az_static_web_app — Azure Static Web Apps
#
# Gov Cloud: Azure Static Web Apps available in usgovvirginia (Standard plan).
#   Free plan NOT available in Gov — always use Standard.
#
# Usage: Client Tier — React 18 / Vite / Tailwind frontend.
###############################################################################

resource "azurerm_static_web_app" "swa" {
  name                = coalesce(var.swa_config.name, "${var.project_name}-${var.environment}-fe-app")
  location            = coalesce(var.swa_config.location, var.location)
  resource_group_name = var.resource_group_name
  sku_tier            = var.swa_config.sku_tier  # "Standard" (Gov requires Standard)
  sku_size            = var.swa_config.sku_size  # "Standard"

  tags = var.tags

  lifecycle {
    # repository_url and repository_branch are set via Azure DevOps git integration
    # (managed outside Terraform). Ignore to prevent disconnecting the deployment pipeline.
    ignore_changes = [
      repository_url,
      repository_branch,
      repository_token,
    ]
  }
}
