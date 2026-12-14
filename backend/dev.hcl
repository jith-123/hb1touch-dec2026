# Backend partial configuration — Dev environment
#
# Usage:
#   terraform init -backend-config=backend/dev.hcl
#
# Prerequisites (bootstrap — run once per subscription):
#   az group create -n rg-rpm-tfstate-dev -l eastus
#   az storage account create -n strpmstate001 -g rg-rpm-tfstate-dev \
#     --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false
#   az storage container create -n tfstate --account-name strpmstate001
#
# Gov equivalent location: usgovvirginia
# Auth: Entra ID (no storage key required — use_azuread_auth = true)

resource_group_name  = "rg-rpm-tfstate-dev"
storage_account_name = "stgrpmstate001"
container_name       = "tfstate"
key                  = "rpm/dev.terraform.tfstate"
use_azuread_auth     = true
