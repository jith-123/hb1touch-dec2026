# RPM Infrastructure — Complete Reference Guide

> **Repo:** `rpm-infra` · **IaC:** Terraform ≥ 1.6.0 · **Provider:** azurerm ~> 4.78  
> **Environments:** `dev` · `demo` · _(uat / prod — future)_

---

## Table of Contents

1. [Architecture Overview](#1-architecture-overview)
2. [Repository Structure](#2-repository-structure)
3. [Environments at a Glance](#3-environments-at-a-glance)
4. [Terraform File Roles](#4-terraform-file-roles)
5. [tfvars File Strategy](#5-tfvars-file-strategy)
6. [Secrets Strategy](#6-secrets-strategy)
7. [Bootstrap: TF State Storage from Scratch](#7-bootstrap-tf-state-storage-from-scratch)
8. [Day-to-Day Terraform Commands](#8-day-to-day-terraform-commands)
9. [Feature Flags Reference](#9-feature-flags-reference)
10. [Networking — Subnets per Environment](#10-networking--subnets-per-environment)
11. [Module Inventory](#11-module-inventory)
12. [The Self-Hosted ADO Agent VM (Demo Only)](#12-the-self-hosted-ado-agent-vm-demo-only)
13. [Key Vault — Auto vs Manual Secrets](#13-key-vault--auto-vs-manual-secrets)
14. [How to Add a New Environment Variable](#14-how-to-add-a-new-environment-variable)
15. [How to Add a New Secret](#15-how-to-add-a-new-secret)
16. [Private Endpoints Strategy](#16-private-endpoints-strategy)
17. [Gov Cloud Migration Path](#17-gov-cloud-migration-path)
18. [Provider & Version Pinning](#18-provider--version-pinning)

---

## 1. Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│  Client Tier                                            │
│    Static Web App (React SPA) → Front Door → APIM      │
├─────────────────────────────────────────────────────────┤
│  Application Tier                                       │
│    App Service (BE .NET API)                            │
│    Flex Consumption Function App (Python ingestion)     │
├─────────────────────────────────────────────────────────┤
│  AI / Processing Tier                                   │
│    AI Foundry (AIServices) · OpenAI · AI Search         │
│    Document Intelligence · AI Foundry Projects          │
├─────────────────────────────────────────────────────────┤
│  Data Tier                                              │
│    Cosmos DB (serverless) · Azure SQL (serverless GP)   │
│    Service Bus · Blob Storage                           │
├─────────────────────────────────────────────────────────┤
│  Platform Services                                      │
│    Key Vault · Log Analytics + App Insights · ACR       │
│    VNet + NSGs + Private Endpoints (Demo/Prod)          │
└─────────────────────────────────────────────────────────┘
```

All secrets flow exclusively through **Key Vault** using **Managed Identity** — no connection strings in app settings.

---

## 2. Repository Structure

```
rpm-infra/
├── main.tf              # Root module — orchestrates all child modules
├── variables.tf         # All root variable declarations + feature flags type
├── outputs.tf           # Root outputs (resource IDs, endpoints)
├── roles.tf             # All RBAC role assignments (Managed Identity → resources)
├── providers.tf         # AzureRM + AzureAD + Random provider config
├── versions.tf          # Terraform + provider version constraints
│
├── backend/
│   ├── dev.hcl          # Dev  TF state backend config (storage account + container)
│   └── demo.hcl         # Demo TF state backend config
│
├── env/
│   ├── dev.tfvars           # Dev infrastructure values (feature flags, networking, resource configs)
│   ├── dev-app.tfvars       # Dev non-secret app/function environment variables
│   ├── dev-secrets.tfvars   # Dev external/manual KV secret placeholder definitions
│   ├── demo.tfvars          # Demo infrastructure values
│   ├── demo-app.tfvars      # Demo non-secret app/function environment variables
│   └── demo-secrets.tfvars  # Demo external/manual KV secret placeholder definitions
│
├── modules/             # Reusable child modules (one per Azure service)
│   ├── az_resource_group/
│   ├── az_vnet/
│   ├── az_nsg/
│   ├── az_key_vault/
│   ├── az_storage_account/
│   ├── az_log_analytics/
│   ├── az_openai/
│   ├── az_ai_search/
│   ├── az_ai_foundry/
│   ├── az_document_intelligence/
│   ├── az_cosmos_db/
│   ├── az_sql_database/
│   ├── az_service_bus/
│   ├── az_function_app_flex/
│   ├── az_app_service/
│   ├── az_container_apps/
│   ├── az_container_registry/
│   ├── az_api_management/
│   ├── az_static_web_app/
│   ├── az_front_door/
│   ├── az_private_endpoint/
│   ├── az_private_dns_zone/
│   └── az_vm/
│
├── scripts/
│   ├── install-agent.sh     # Bootstrap script for self-hosted ADO agent VM
│   └── run-agent-setup.sh   # Helper to re-run agent registration
│
└── docs/
    └── INFRASTRUCTURE.md    # ← this file
```

---

## 3. Environments at a Glance

| Feature / Resource | Dev | Demo |
| --- | --- | --- |
| **Azure Environment** | Public | Public |
| **Subscription** | c55156e3-... | c55156e3-... (same) |
| **Location** | eastus | eastus |
| **VNet Address Space** | 10.10.0.0/16 | 10.20.0.0/16 |
| **Resource Group** | rpm-dev-rg | rpm-demo-rg |
| **TF State Storage** | strpmstate001 / rg-rpm-tfstate-dev | stgrpmstate002 / rg-rpm-tfstate-demo |
| **Key Vault** | rpm-dev-kv | rpm-demo-kv |
| **Storage Account** | rpmdevstg | rpmdemostg |
| **Private Endpoints** | ❌ disabled (cost saving) | ✅ enabled |
| **API Management** | ❌ disabled | ✅ Developer_1 External |
| **Front Door** | ❌ disabled | ✅ Standard |
| **Static Web App** | ✅ | ✅ |
| **App Service** | ✅ B1 | ✅ B1 |
| **Flex Function App** | ✅ FC1 (rpm-dev-ingestion-app) | ✅ FC1 (rpm-demo-ingestion-app) |
| **AI Foundry** | ✅ | ✅ |
| **OpenAI** | ✅ (via Foundry) | ✅ (via Foundry) |
| **AI Search** | ✅ basic SKU | ✅ standard SKU |
| **Document Intelligence** | ✅ S0 | ✅ S0 |
| **Cosmos DB** | ✅ serverless | ✅ serverless |
| **Azure SQL** | ✅ GP_S_Gen5_2 serverless | ✅ GP_S_Gen5_2 serverless |
| **Service Bus** | ✅ Standard | ✅ Standard |
| **Container Registry** | ✅ Basic | ✅ Basic |
| **Self-Hosted ADO Agent VM** | ❌ | ✅ Standard_D2alds_v7 |
| **Bastion Subnet** | ✅ (reserved) | ✅ (reserved) |
| **APIM Subnet** | ❌ commented out | ✅ snet-apim /27 |
| **ACR Private Endpoint** | ❌ Basic SKU (no PE) | ❌ Basic SKU (no PE) |
| **Cost Center** | cc-dev-001 | cc-demo-001 |

### Why the VM exists in Demo but not Dev

Demo has a **self-hosted Azure DevOps agent VM** (`rpm-demo-agent-01-vm`, `Standard_D2alds_v7`) in `snet-agents`.  
This VM is needed because:

- Demo uses **private endpoints** — ACR, App Service, Function App are not publicly reachable.
- The Microsoft-hosted ADO agents cannot reach resources behind private endpoints.
- The VM registers itself into ADO pool `rpm-demo-agents` on first boot via `install-agent.sh`.
- It installs: Azure CLI, Docker CE, .NET SDK 9, Node.js 20, SWA CLI.
- It fetches the ADO PAT from Key Vault (`devops-agent-pat`) using Managed Identity — no password stored anywhere.

**Dev** doesn't need the VM because private endpoints are disabled and Microsoft-hosted agents work fine.

---

## 4. Terraform File Roles

| File | Purpose |
| --- | --- |
| `main.tf` | Calls every child module; wires subnet IDs, DNS zone names, private endpoints. Feature flags control `count = 0` to skip modules. |
| `variables.tf` | Declares all input variables. Includes the full `features` object type with optional booleans. Typed configs for VNet, NSG, KV, SQL, Cosmos, etc. |
| `outputs.tf` | Exports resource IDs and endpoints after apply (Key Vault ID, storage endpoint, etc.). |
| `roles.tf` | All `azurerm_role_assignment` resources in one place. Gated by feature flags. Assigns AcrPull, KV Secrets User, Storage Blob Contributor, etc. to Managed Identities. |
| `providers.tf` | AzureRM provider block. Enables all required resource providers (`Microsoft.App`, `Microsoft.Web`, etc.). |
| `versions.tf` | Pins Terraform ≥ 1.6.0 and provider versions. |

---

## 5. tfvars File Strategy

Three files are passed per environment. They are **deliberately split** to separate concerns:

```
terraform apply \
  -var-file=env/<env>.tfvars \
  -var-file=env/<env>-app.tfvars \
  -var-file=env/<env>-secrets.tfvars
```

### `env/<env>.tfvars` — Infrastructure Config

Everything about the Azure **resources themselves**:
- Feature flags (`features = { enable_xxx = true/false }`)
- Subscription ID, tenant ID, location
- VNet address spaces, subnet definitions, NSG rules
- Resource SKUs (SQL, Cosmos, AI Search, ACR, Service Bus)
- Resource-level configs (OpenAI deployments, Cosmos containers, SQL databases)
- KV secrets that the **Flex app** reads from KV at runtime (`kv_secrets` in `flex_function_config`)

> **Rule:** If it affects what Azure resource gets created or how it's configured → it goes here.

### `env/<env>-app.tfvars` — Non-Secret Application Env Vars

Two variables:
- `app_env_vars` — environment variables for the **.NET App Service** (currently mostly commented out — populated when real app deploys)
- `flex_app_env_vars` — environment variables for the **Python Flex Function App** (active — all non-secret config lives here)

> **Rule:** If it's an env var the app reads at runtime AND it's not a secret (no key, no connection string, no token) → it goes here.  
> Examples: endpoint URLs, deployment names, feature flags, batch sizes, index names.

### `env/<env>-secrets.tfvars` — External Secret Placeholders

Only secrets that **come from outside Azure** and Terraform cannot auto-generate:
- ADO PAT (`devops-agent-pat`)
- APIM subscription key
- Service Principal client IDs / secrets
- Any third-party API keys

> **Rule:** If Terraform can derive the secret from an Azure resource output (SQL password, storage key, cosmos key, etc.) → DO NOT put it here. Terraform writes those to KV automatically.  
> Only put something here if a human must paste a value from outside Azure.

---

## 6. Secrets Strategy

### Tier 1 — Terraform Auto-Managed (written to KV on apply)

| KV Secret Name | Source |
| --- | --- |
| `sql-admin-password` | `random_password` resource |
| `sql-connstring-<db>` | Built from SQL FQDN + password |
| `sql-pyodbc-connstring-<db>` | ODBC format for Python (pyodbc/SQLAlchemy) |
| `storage-connection-string` | `primary_connection_string` output |
| `servicebus-connection-string` | `primary_connection_string` output |
| `cosmos-primary-key` | `primary_key` output |
| `openai-api-key` | `primary_access_key` output |
| `foundry-api-key` | AI Foundry primary key |
| `ai-search-admin-key` | `primary_key` output |
| `ai-search-query-key` | `secondary_key` output |
| `appinsights-connection-string` | App Insights connection string |

### Tier 2 — App Runtime Secrets (wired via `kv_secrets` in tfvars)

These are KV references injected as environment variables into the Flex app or App Service at deploy time. Defined in `flex_function_config.function_apps[*].kv_secrets` inside `env/<env>.tfvars`.

```hcl
kv_secrets = [
  { env_key = "AZURE_OPENAI_API_KEY", secret_name = "foundry-api-key" },
  { env_key = "COSMOS_ACCOUNT_KEY",   secret_name = "cosmos-primary-key" },
  ...
]
```

The app reads the env var name (`AZURE_OPENAI_API_KEY`); Terraform resolves the KV reference.

### Tier 3 — Manual Secrets (defined in `<env>-secrets.tfvars`)

Terraform creates these KV entries with a `placeholder` value on first apply.  
A human must update the real value in KV portal before the feature that uses it works.

```hcl
kv_secret_definitions = [
  {
    name        = "devops-agent-pat"
    placeholder = "PAT_TOKEN"
    description = "Azure DevOps PAT — replace before VM deploy"
  },
]
```

---

## 7. Bootstrap: TF State Storage from Scratch

Run these commands **once per environment** before the first `terraform init`. These create the storage account that holds the `.tfstate` file. They live in a **separate resource group** from the main app resources so they are never destroyed by Terraform.

### Dev Bootstrap

```bash
# 1. Create dedicated RG for state storage
az group create \
  --name rg-rpm-tfstate-dev \
  --location eastus

# 2. Create storage account (globally unique name)
az storage account create \
  --name strpmstate001 \
  --resource-group rg-rpm-tfstate-dev \
  --sku Standard_LRS \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false

# 3. Create the state container
az storage container create \
  --name tfstate \
  --account-name strpmstate001

# 4. Enable blob soft-delete + 30-day retention on the state container
az storage account blob-service-properties update \
  --account-name strpmstate001 \
  --resource-group rg-rpm-tfstate-dev \
  --enable-delete-retention true \
  --delete-retention-days 30 \
  --enable-container-delete-retention true \
  --container-delete-retention-days 30

# 5. Grant yourself Storage Blob Data Contributor
az role assignment create \
  --role "Storage Blob Data Contributor" \
  --assignee "<your-entra-object-id>" \
  --scope "/subscriptions/c55156e3-2d3e-4dbf-8372-d6577aa36e8b/resourceGroups/rg-rpm-tfstate-dev/providers/Microsoft.Storage/storageAccounts/strpmstate001"
```

### Demo Bootstrap

```bash
az group create \
  --name rg-rpm-tfstate-demo \
  --location eastus

az storage account create \
  --name stgrpmstate002 \
  --resource-group rg-rpm-tfstate-demo \
  --sku Standard_LRS \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false

az storage container create \
  --name tfstate \
  --account-name stgrpmstate002

az storage account blob-service-properties update \
  --account-name stgrpmstate002 \
  --resource-group rg-rpm-tfstate-demo \
  --enable-delete-retention true \
  --delete-retention-days 30 \
  --enable-container-delete-retention true \
  --container-delete-retention-days 30

az role assignment create \
  --role "Storage Blob Data Contributor" \
  --assignee "<your-entra-object-id>" \
  --scope "/subscriptions/c55156e3-2d3e-4dbf-8372-d6577aa36e8b/resourceGroups/rg-rpm-tfstate-demo/providers/Microsoft.Storage/storageAccounts/stgrpmstate002"
```

> **Auth:** State is accessed via Entra ID (`use_azuread_auth = true`) — no storage account key is needed or used.

---

## 8. Day-to-Day Terraform Commands

### Initialize (required after first clone or backend change)

```bash
# Dev
terraform init -backend-config=backend/dev.hcl

# Demo
terraform init -backend-config=backend/demo.hcl

# Reconfigure backend (switch environments or after backend.hcl change)
terraform init -backend-config=backend/demo.hcl -reconfigure
```

### Plan

```bash
# Dev — full plan
terraform plan \
  -var-file=env/dev.tfvars \
  -var-file=env/dev-app.tfvars \
  -var-file=env/dev-secrets.tfvars

# Demo — full plan
terraform plan \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars

# Targeted plan (single module)
terraform plan \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars \
  -target=module.function_app_flex

# Save plan to file (recommended before apply in shared envs)
terraform plan \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars \
  -out=demo.tfplan
```

### Apply

```bash
# Apply saved plan
terraform apply demo.tfplan

# Dev — direct apply
terraform apply \
  -var-file=env/dev.tfvars \
  -var-file=env/dev-app.tfvars \
  -var-file=env/dev-secrets.tfvars

# Demo — direct apply
terraform apply \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars

# Targeted apply (single module)
terraform apply \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars \
  -target=module.function_app_flex
```

### Other Useful Commands

```bash
# Show current state
terraform state list

# Show a specific resource
terraform state show module.function_app_flex[0].azurerm_linux_function_app.flex["rpm-demo-ingestion-app"]

# Refresh state without making changes
terraform refresh \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars

# Destroy (CAUTION — prompts for confirmation)
terraform destroy \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars
```

---

## 9. Feature Flags Reference

Feature flags live in the `features` object in `env/<env>.tfvars`. Setting a flag to `false` sets `count = 0` on that module — the resource is completely skipped with no code changes.

| Flag | Dev | Demo | Notes |
| --- | --- | --- | --- |
| `enable_resource_group` | ✅ | ✅ | Always true |
| `enable_vnet` | ✅ | ✅ | Always true |
| `enable_nsg` | ✅ | ✅ | Always true |
| `enable_log_analytics` | ✅ | ✅ | Always true |
| `enable_app_insights` | ✅ | ✅ | Linked to LAW |
| `enable_key_vault` | ✅ | ✅ | Always true |
| `enable_storage_account` | ✅ | ✅ | Always true |
| `enable_container_registry` | ✅ | ✅ | Basic SKU both envs |
| `enable_private_endpoints` | ❌ | ✅ | Master switch for all PE + DNS |
| `enable_acr_pe` | ❌ | ❌ | Basic SKU can't have PE |
| `enable_openai_pe` | ❌ | ❌ | Public in both; true in prod |
| `enable_document_intelligence_pe` | ❌ | ❌ | Public in both; true in prod |
| `enable_ai_foundry_pe` | ❌ | ❌ | Public in both; true in prod |
| `enable_ai_search_pe` | ❌ | ❌ | Blocked by Foundry Capability Host |
| `enable_service_bus_pe` | ❌ | ❌ | Requires Premium SKU |
| `enable_sql_database` | ✅ | ✅ | Serverless GP_S_Gen5_2 |
| `enable_cosmos_db` | ✅ | ✅ | Serverless |
| `enable_service_bus` | ✅ | ✅ | Standard SKU |
| `enable_openai` | ✅ | ✅ | Via AI Foundry account |
| `enable_ai_search` | ✅ | ✅ | basic / standard SKU |
| `enable_document_intelligence` | ✅ | ✅ | S0 |
| `enable_ai_foundry` | ✅ | ✅ | AIServices resource |
| `enable_app_service` | ✅ | ✅ | B1 plan, nginx bootstrap |
| `enable_function_app_flex` | ✅ | ✅ | FC1, Python 3.11 |
| `enable_api_management` | ❌ | ✅ | Developer_1 External |
| `enable_static_web_app` | ✅ | ✅ | Standard SKU, eastus2 |
| `enable_front_door` | ❌ | ✅ | Standard_AzureFrontDoor |
| `enable_vm` | ❌ | ✅ | Self-hosted ADO agent |

---

## 10. Networking — Subnets per Environment

### Dev — VNet `10.10.0.0/16`

| Subnet | CIDR | Purpose | Delegation |
| --- | --- | --- | --- |
| `snet-app` | 10.10.1.0/24 | Container Apps (future) | Microsoft.App/environments |
| `snet-data` | 10.10.2.0/24 | Data services | — |
| `snet-func-flex` | 10.10.5.0/24 | Flex Function App (FC1) | Microsoft.App/environments |
| `snet-web` | 10.10.6.0/24 | App Service Web Apps | Microsoft.Web/serverFarms |
| `snet-private-endpoints` | 10.10.10.0/24 | Private endpoints (reserved) | — |
| `AzureBastionSubnet` | 10.10.255.0/27 | Bastion (reserved) | — |
| `snet-agents` | 10.10.8.0/24 | ADO agent VMs (reserved) | — |
| `snet-apim` | _(commented out)_ | APIM (disabled in dev) | — |

### Demo — VNet `10.20.0.0/16`

| Subnet | CIDR | Purpose | Delegation |
| --- | --- | --- | --- |
| `snet-app` | 10.20.1.0/24 | App Service | Microsoft.Web/serverFarms |
| `snet-data` | 10.20.2.0/24 | Data services | — |
| `snet-apim` | 10.20.4.0/27 | APIM (min /27 = 32 IPs) | — |
| `snet-func-flex` | 10.20.6.0/24 | Flex Function App (FC1) | Microsoft.App/environments |
| `snet-web` | 10.20.7.0/24 | App Service Web Apps | Microsoft.Web/serverFarms |
| `snet-agents` | 10.20.8.0/24 | ADO agent VMs | — |
| `snet-private-endpoints` | 10.20.10.0/24 | Private endpoints | — |
| `AzureBastionSubnet` | 10.20.255.0/27 | Bastion | — |

---

## 11. Module Inventory

Each module under `modules/` follows the same structure:
- `<service>.tf` — resource definitions
- `variables.tf` — module input variables
- `outputs.tf` — module outputs (IDs, endpoints, keys)

| Module | Provisions |
| --- | --- |
| `az_resource_group` | Resource Group |
| `az_vnet` | VNet + Subnets |
| `az_nsg` | NSGs + Rules |
| `az_key_vault` | Key Vault (RBAC mode) |
| `az_storage_account` | Storage Account + Containers + CORS |
| `az_log_analytics` | Log Analytics Workspace + App Insights |
| `az_openai` | Azure OpenAI resource + model deployments |
| `az_ai_search` | AI Search service |
| `az_ai_foundry` | AIServices (Foundry) account + projects |
| `az_document_intelligence` | Document Intelligence service |
| `az_cosmos_db` | Cosmos DB account + databases + containers |
| `az_sql_database` | SQL Server + databases + admin password in KV |
| `az_service_bus` | Service Bus namespace + queues + topics |
| `az_function_app_flex` | Flex Consumption Function App (FC1) |
| `az_app_service` | App Service Plan + Web Apps |
| `az_container_registry` | ACR |
| `az_api_management` | API Management (Developer/Standard) |
| `az_static_web_app` | Static Web App |
| `az_front_door` | Front Door Standard/Premium + endpoints + routes |
| `az_private_endpoint` | Private Endpoint + NIC |
| `az_private_dns_zone` | Private DNS Zone + VNet link + A records |
| `az_vm` | Ubuntu VM + Custom Script Extension (ADO agent) |

### Resource Locks

`CanNotDelete` management locks are applied at the resource level on the three stateful data services to prevent accidental destruction. The lock is co-located inside each module and toggled via `enable_lock` in the respective config object in `env/<env>.tfvars`.

| Resource | Lock scope | Flag |
| --- | --- | --- |
| Storage Account | `azurerm_storage_account.sa` | `storage_config.enable_lock` |
| SQL Server | `azurerm_mssql_server.sql_srv` (covers all databases) | `sql_config.enable_lock` |
| Cosmos DB Account | `azurerm_cosmosdb_account.cosmos` | `cosmos_config.enable_lock` |

Both `dev` and `demo` have `enable_lock = true`. To remove a lock before a planned destroy, set `enable_lock = false` and apply targeted before running `terraform destroy`.

---

## 12. The Self-Hosted ADO Agent VM (Demo Only)

**Why it's needed:** Demo has private endpoints. CI/CD pipelines using Microsoft-hosted agents cannot reach resources (ACR push, App Service deploy, etc.) over the public internet once private endpoints lock them down.

**What it does:**
- VM size: `Standard_D2alds_v7` (AMD, 2 vCPU, 4 GB, ~$69.50/mo) in `snet-agents`
- On first boot, `install-agent.sh` runs via Azure Custom Script Extension and:
  1. Installs Azure CLI, Docker CE, .NET SDK 9, Node.js 20, SWA CLI
  2. Fetches the ADO PAT from Key Vault (`devops-agent-pat`) using VM Managed Identity
  3. Downloads and registers the ADO agent into pool `rpm-demo-agents`
  4. Registers the agent as a `systemd` service (`azp-agent`) that starts on reboot

**Prerequisites before enabling `enable_vm = true`:**
1. Create ADO agent pool `rpm-demo-agents` in Azure DevOps
2. Generate an ADO PAT with _Agent Pools: Read & Manage_ permission
3. Set the PAT as the real value of KV secret `devops-agent-pat` (replace the placeholder)
4. Apply — the VM will self-configure on boot

**To add a second agent:** add a second entry to `vm_config` in `env/demo.tfvars`:
```hcl
vm_config = [
  { agent_name_suffix = "01", vm_size = "Standard_D2alds_v7", ... },
  { agent_name_suffix = "02", vm_size = "Standard_D2alds_v7", ... },  # ← add this
]
```

---

## 13. Key Vault — Auto vs Manual Secrets

### Auto-managed by Terraform (never touch these manually)

These are created or updated on every `terraform apply` from resource outputs:

```
sql-admin-password
sql-connstring-reference-payroll-model
sql-pyodbc-connstring-reference-payroll-model
storage-connection-string
servicebus-connection-string
cosmos-primary-key
openai-api-key
foundry-api-key
ai-search-admin-key
ai-search-query-key
appinsights-connection-string
```

### Manual secrets (set in KV portal after first apply)

These are created by Terraform with a `placeholder` value and must be updated manually:

| Secret Name | Who sets it | Used by |
| --- | --- | --- |
| `devops-agent-pat` | DevOps engineer | ADO agent VM bootstrap |
| `apim-subscription-key` | DevOps engineer | API consumers |
| `doc-intelligence-key` | DevOps engineer | Flex Function App |
| `language-service-key` | DevOps engineer | Flex Function App (future) |
| `RPM-AzureClientId` | App team | BE .NET App Service |
| `RPM-CosmosAccountKey` | App team | BE .NET App Service |
| `RPM-SqlConnectionString` | App team | BE .NET App Service |
| `RPM-AppInsightsConnectionString` | App team | BE .NET App Service |
| `RPM-ServiceBusConnectionString` | App team | BE .NET App Service |

---

## 14. How to Add a New Environment Variable

> For non-secret env vars that the app reads at runtime.

**Step 1:** Open `env/<env>-app.tfvars`

**Step 2:** Add the variable to the appropriate block:
- `flex_app_env_vars` → Python Flex Function App
- `app_env_vars` → .NET App Service

```hcl
flex_app_env_vars = {
  # ── OpenAI config ──────────────────────────────────
  "AZURE_OPENAI_CHAT_DEPLOYMENT" = "gpt-5.4-mini"   # ← add here
}
```

**Step 3:** Run plan + apply targeting the affected module:
```bash
terraform plan \
  -var-file=env/demo.tfvars \
  -var-file=env/demo-app.tfvars \
  -var-file=env/demo-secrets.tfvars \
  -target=module.function_app_flex
```

> If the variable needs to exist in **both dev and demo**, update both `dev-app.tfvars` and `demo-app.tfvars`.

---

## 15. How to Add a New Secret

### Case A — Secret comes from an Azure resource (Terraform auto-manages)

No action needed — the module writes the secret to KV automatically on apply.  
Wire it to the app via `kv_secrets` in `env/<env>.tfvars`:

```hcl
flex_function_config = {
  function_apps = [
    {
      name = "rpm-demo-ingestion-app"
      kv_secrets = [
        { env_key = "MY_NEW_ENV_VAR", secret_name = "my-kv-secret-name" },  # ← add here
      ]
    }
  ]
}
```

### Case B — Secret comes from outside Azure (manual)

**Step 1:** Add a placeholder entry to `env/<env>-secrets.tfvars`:

```hcl
kv_secret_definitions = [
  {
    name        = "my-external-api-key"
    placeholder = "REPLACE_ME"
    description = "External service API key — replace after deploy"
  },
]
```

**Step 2:** Apply (creates the KV entry with placeholder value).

**Step 3:** Update the real value in KV portal.

**Step 4:** Wire to the app via `kv_secrets` in `env/<env>.tfvars` (same as Case A above).

---

## 16. Private Endpoints Strategy

The `enable_private_endpoints` flag in `features` is the **master switch** — setting it to `false` skips all PE and DNS zone modules entirely.

Individual service PE flags allow fine-grained control:

| Flag | Why disabled in demo |
| --- | --- |
| `enable_acr_pe` | Basic SKU does not support Private Link — requires Premium |
| `enable_service_bus_pe` | Standard SKU does not support PE — requires Premium |
| `enable_ai_search_pe` | Foundry Capability Host (Standard Agent) is blocked when AI Search has a PE |
| `enable_openai_pe` | Public access needed in Demo; enable in Prod |
| `enable_document_intelligence_pe` | Public access in Demo; enable in Prod |
| `enable_ai_foundry_pe` | Public access in Demo; enable in Prod |

Private endpoints land in `snet-private-endpoints`. Each PE gets a corresponding Private DNS Zone and VNet link so internal DNS resolution works without custom DNS servers.

DNS zone names are environment-aware — `var.azure_environment = "usgovernment"` automatically switches all zone suffixes to `.usgovcloudapi.net` / `.azure.us` equivalents.

---

## 17. Gov Cloud Migration Path

When a US Government subscription is issued, the **only changes required** are:

In `env/<env>.tfvars`:
```hcl
azure_environment = "usgovernment"   # was "public"
location          = "usgovvirginia"  # was "eastus"
```

All resource types, SKUs, and DNS zone names in this project are pre-validated for Azure Government. The `locals.dns_zones` block in `main.tf` switches all private DNS zone names automatically based on `azure_environment`.

---

## 18. Provider & Version Pinning

| Tool/Provider | Version | Constraint |
| --- | --- | --- |
| Terraform | ≥ 1.6.0 | Required for `optional()` with inline defaults on nested objects |
| azurerm | ~> 4.78 | Pins to 4.78.x — gets security patches, never jumps to 5.x |
| azuread | ~> 3.4 | Latest stable aligned with azurerm 4.x |
| random | ~> 3.7 | Used for unique name generation |
| tls | ~> 4.x | Used for VM SSH key generation |

The `~>` constraint means: `>= X.Y.0, < (X+1).0.0` — safe minor/patch upgrades, no major version jumps.

To upgrade providers:
```bash
terraform init -upgrade
```
Then review the plan carefully before applying.
