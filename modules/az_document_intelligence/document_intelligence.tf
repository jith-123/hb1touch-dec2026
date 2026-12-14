###############################################################################
# az_document_intelligence — Azure AI Document Intelligence
#
# Gov Cloud: Available in usgovvirginia.
#   SKU: S0 (only tier in Gov — same as OpenAI, Cognitive Services).
#   Auth: Entra ID RBAC via Managed Identity (no API keys in prod).
#   Private Endpoint: Caller creates PE via az_private_endpoint module.
#   Subresource name for PE: "account"
#
# Usage: Content Management — document ingestion, form extraction.
###############################################################################

resource "azurerm_cognitive_account" "docint" {
  name                = coalesce(var.doc_intelligence_config.name, "${var.project_name}-${var.environment}-docint")
  location            = var.location
  resource_group_name = var.resource_group_name
  kind                = "FormRecognizer"  # API kind for Document Intelligence
  sku_name            = var.doc_intelligence_config.sku_name  # S0 — only tier in Gov

  custom_subdomain_name         = coalesce(var.doc_intelligence_config.custom_subdomain_name, "${var.project_name}-${var.environment}-docint")
  public_network_access_enabled = var.doc_intelligence_config.public_network_access_enabled

  identity {
    type = "SystemAssigned"
  }

  dynamic "network_acls" {
    for_each = var.doc_intelligence_config.network_acls != null ? [var.doc_intelligence_config.network_acls] : []
    content {
      default_action = network_acls.value.default_action
      ip_rules       = network_acls.value.ip_rules
    }
  }

  tags = var.tags
}
