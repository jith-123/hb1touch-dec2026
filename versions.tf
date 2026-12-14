###############################################################################
# Terraform Core & Provider Version Constraints
#
# Why these versions:
#   azurerm ~> 4.78 — Latest stable (4.78.0, published 2026-06-19). Pins to the
#                     4.78.x patch series — gets security fixes, never jumps to
#                     a breaking 5.x. Full AI service support: OpenAI (S0),
#                     AI Search (standard), ML Workspace, ACR — all validated
#                     for Azure Government (usgovvirginia).
#
#   azuread ~> 3.4  — Latest stable aligned with azurerm 4.x; supports both
#                     AAD Global and AAD US Government endpoints.
#
#   random  ~> 3.7  — Latest stable; used for globally-unique resource name
#                     suffixes (e.g., storage account names).
#
# Version constraint semantics (~>):
#   ~> 4.78  =  >= 4.78.0, < 5.0.0   ← what we use (safe, gets patches)
#   ~> 4.0   =  >= 4.0.0,  < 5.0.0   ← too broad (silent minor jumps)
#   = 4.78.0 =  exact pin             ← too strict (misses security patches)
#
# Minimum Terraform: 1.6.0
#   → Required for optional() with inline defaults on complex object variables
#     (e.g., optional(string, "Disabled") inside nested type constraints).
#
# Gov Cloud strategy (decision log):
#   All SKU / tier / service choices are validated against:
#   https://azure.microsoft.com/en-us/explore/global-infrastructure/government/
#   Moving from public → usgovernment requires only location + environment
#   variable changes — no resource type or SKU changes are needed.
###############################################################################

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.78"  # 4.78.0 — latest as of 2026-06-19
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.4"   # latest stable aligned with azurerm 4.x
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"   # latest stable
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"   # SSH key generation for agent VM
    }
  }

  # Partial backend — remainder supplied per-environment via:
  #   terraform init -backend-config=backend/<env>.hcl
  backend "azurerm" {}
}
