###############################################################################
# roles.tf — Managed Identity RBAC Role Assignments
#
# All azurerm_role_assignment resources in one place.
# Gated by feature flags — only created when the resource exists.
#
# Import existing manual assignments before first apply:
#   terraform import azurerm_role_assignment.aca_acr_pull <id>
#   terraform import azurerm_role_assignment.aca_kv_secrets_user <id>
###############################################################################

locals {
  _acr_id = try(module.container_registry[0].acr_id, null)
  _kv_id  = try(module.key_vault[0].key_vault_id, null)

  # Container App MI principal IDs (map of app_name → principal_id)
  _aca_principal_ids = (
    var.features.enable_container_apps
    ? module.container_apps[0].app_principal_ids
    : {}
  )

  # Function App Flex MI principal IDs (map of app_name → principal_id)
  _flex_principal_ids = (
    var.features.enable_function_app_flex
    ? module.function_app_flex[0].principal_ids
    : {}
  )

  # App Service Web App MI principal IDs (map of app_name → principal_id)
  _web_principal_ids = (
    var.features.enable_app_service
    ? module.app_service[0].web_app_principal_ids
    : {}
  )
}

# ── Container App — AcrPull on ACR ───────────────────────────────────────────
# Allows Container App to pull images from rpmdevacr without admin keys.
resource "azurerm_role_assignment" "aca_acr_pull" {
  for_each             = var.features.enable_container_apps && var.features.enable_container_registry ? local._aca_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "AcrPull"
  scope                = local._acr_id
}

# ── Container App — Key Vault Secrets User on KV ─────────────────────────────
# Allows Container App MI to read secrets from rpm-dev-kv at runtime.
resource "azurerm_role_assignment" "aca_kv_secrets_user" {
  for_each             = var.features.enable_container_apps && var.features.enable_key_vault ? local._aca_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "Key Vault Secrets User"
  scope                = local._kv_id
}

# ── Function App Flex — Key Vault Secrets User on KV ─────────────────────────
# Allows each Flex Function App MI to read secrets from rpm-dev-kv at runtime.
resource "azurerm_role_assignment" "flex_kv_secrets_user" {
  for_each             = var.features.enable_function_app_flex && var.features.enable_key_vault ? local._flex_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "Key Vault Secrets User"
  scope                = local._kv_id
}

# ── Function App Flex — Storage roles (SystemAssignedIdentity auth) ──────────
# FC1 with storage_authentication_type = "SystemAssignedIdentity" requires:
#   Blob Data Contributor — deployment package container read/write
#   Queue Data Contributor — Service Bus trigger state (internal AzureWebJobs queues)
#   Table Data Contributor — Durable Functions checkpoints
resource "azurerm_role_assignment" "flex_storage_blob_contributor" {
  for_each             = var.features.enable_function_app_flex && var.features.enable_storage_account ? local._flex_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "Storage Blob Data Contributor"
  scope                = module.storage_account[0].storage_account_id
}

resource "azurerm_role_assignment" "flex_storage_queue_contributor" {
  for_each             = var.features.enable_function_app_flex && var.features.enable_storage_account ? local._flex_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "Storage Queue Data Contributor"
  scope                = module.storage_account[0].storage_account_id
}

resource "azurerm_role_assignment" "flex_storage_table_contributor" {
  for_each             = var.features.enable_function_app_flex && var.features.enable_storage_account ? local._flex_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "Storage Table Data Contributor"
  scope                = module.storage_account[0].storage_account_id
}

# ── App Service — AcrPull on ACR (when quota approved) ───────────────────────
resource "azurerm_role_assignment" "web_acr_pull" {
  for_each             = var.features.enable_app_service && var.features.enable_container_registry ? local._web_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "AcrPull"
  scope                = local._acr_id
}

# ── App Service — Key Vault Secrets User on KV ───────────────────────────────
resource "azurerm_role_assignment" "web_kv_secrets_user" {
  for_each             = var.features.enable_app_service && var.features.enable_key_vault ? local._web_principal_ids : {}
  principal_id         = each.value
  role_definition_name = "Key Vault Secrets User"
  scope                = local._kv_id
}

# ── Agent VM — Key Vault Secrets User on KV ──────────────────────────────────
# Allows each VM's managed identity to read the ADO PAT secret from Key Vault
# during the Custom Script Extension execution (agent registration).
resource "azurerm_role_assignment" "vm_kv_secrets_user" {
  for_each             = var.features.enable_vm && var.features.enable_key_vault ? { for vm in var.vm_config : vm.agent_name_suffix => vm } : {}
  principal_id         = module.vm[each.key].principal_id
  role_definition_name = "Key Vault Secrets User"
  scope                = local._kv_id

  depends_on = [module.vm, module.key_vault]
}
