# Backend partial configuration — Demo environment
#
# Usage:
#   terraform init -backend-config=backend/demo.hcl
#
# Prerequisites (bootstrap — run once):
#   az group create -n rg-rpm-tfstate-demo -l eastus
#   az storage account create -n stgrpmstate002 -g rg-rpm-tfstate-demo \
#     --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false
#   az storage container create -n tfstate --account-name stgrpmstate002
#   az role assignment create --role "Storage Blob Data Contributor" \
#     --assignee <your-object-id> --scope /subscriptions/.../resourceGroups/rg-rpm-tfstate-demo/...
#
# Auth: Entra ID (no storage key required — use_azuread_auth = true)

resource_group_name  = "rg-rpm-tfstate-demo"
storage_account_name = "stgrpmstate002"
container_name       = "tfstate"
key                  = "rpm/demo.terraform.tfstate"
use_azuread_auth     = true
