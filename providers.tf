###############################################################################
# Provider Configuration
#
# Dual-cloud strategy — Public cloud first, Government cloud ready:
#
#   azure_environment = "public"       → Azure Commercial  (initial deployment)
#   azure_environment = "usgovernment" → Azure US Government (target)
#
# Gov-ready SKU decisions embedded throughout this project:
#   Resource              SKU / Tier          Gov Region Availability
#   ─────────────────     ─────────────────   ─────────────────────────────────
#   Azure OpenAI          S0                  usgovvirginia (since 2023-Q4)
#   Azure AI Search       standard            usgovvirginia
#   Azure ML Workspace    —                   usgovvirginia
#   Container Registry    Premium             usgovvirginia / usgovtexas
#   Key Vault             standard            All Gov regions
#   Storage Account       Standard_LRS / GRS  All Gov regions
#   VMs / ML Compute      Standard_D4s_v5     usgovvirginia / usgovtexas
#   AKS Node pools        Standard_D4s_v5     usgovvirginia
###############################################################################

locals {
  # azuread uses "global" for public Azure; azurerm uses "public"
  azuread_environment = var.azure_environment == "public" ? "global" : var.azure_environment
}

provider "azurerm" {
  subscription_id = var.subscription_id
  environment     = var.azure_environment

  features {
    key_vault {
      # Preserve soft-deleted vaults — prevents accidental permanent deletion
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      # Protect against accidental RG deletion if resources still exist
      prevent_deletion_if_contains_resources = true
    }
    cognitive_account {
      # Preserve soft-deleted OpenAI / Cognitive accounts
      purge_soft_delete_on_destroy = false
    }
  }
}

provider "azuread" {
  tenant_id   = var.tenant_id
  environment = local.azuread_environment
}

provider "random" {}
