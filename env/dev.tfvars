###############################################################################
# Dev Environment Variable Values
#
# Usage:
#   terraform init  -backend-config=backend/dev.hcl
#   terraform plan  -var-file=env/dev.tfvars
#   terraform apply -var-file=env/dev.tfvars
#
# Gov Cloud readiness note:
#   When Gov subscription is received, change:
#     azure_environment = "usgovernment"
#     location          = "usgovvirginia"
#   All SKUs and resource types in this project remain unchanged.
###############################################################################

# ── Cloud ─────────────────────────────────────────────────────────────────────
azure_environment = "public"                              # → "usgovernment" for Gov
subscription_id   = "c55156e3-2d3e-4dbf-8372-d6577aa36e8b"
tenant_id         = "dcbac101-5633-449c-94e2-3f4f250d0e80"

# ── Project / Environment ─────────────────────────────────────────────────────
project_name = "rpm"
environment  = "dev"
location     = "eastus"                                   # Gov equiv: usgovvirginia
cost_center  = "cc-dev-001"

# ── Tags ──────────────────────────────────────────────────────────────────────
default_tags = {
  owner       = "platform-team"
  team        = "devops"
  environment = "dev"
  repo        = "rpm-0.5"
}

# ── Feature Flags ─────────────────────────────────────────────────────────────
features = {
  enable_resource_group     = true
  enable_vnet               = true
  enable_nsg                = true
  enable_log_analytics      = true
  enable_app_insights       = true   # Application Insights linked to rpm-dev-law
  enable_key_vault          = true
  enable_storage_account    = true
  enable_container_registry = true
  enable_acr_pe                    = false  # Basic SKU in dev — no PE support; set true in prod (Premium)
  enable_openai_pe                 = false  # public access in dev
  enable_document_intelligence_pe  = false  # public access in dev
  enable_ai_foundry_pe             = false  # public access in dev

  # PE disabled in dev — not needed, saves cost. Enable in UAT/Prod.
  # Arch can toggle any service off via features.enable_* = false without code changes.
  enable_private_endpoints  = false

  enable_sql_database       = true
  enable_cosmos_db          = true
  enable_service_bus        = true

  enable_openai                = true
  enable_ai_search             = true
  enable_document_intelligence = true

  enable_container_apps  = false  # disabled — removed to save cost (LB + CAE infra)
  enable_app_service     = true   # quota approved 2026-07-06
  enable_function_app_flex = true  # FC1 — no VM quota needed

  enable_api_management  = false

  # Static Web App
  enable_static_web_app  = true

  # Front Door disabled in dev — cost saving (~$35/mo). Enable for Demo/UAT/Prod.
  enable_front_door      = false

  # AI Foundry (AIServices — new Foundry experience)
  enable_ai_foundry      = true

  enable_vm = false   # self-hosted ADO agent — enable after PAT set in KV
}

# ── Virtual Network ───────────────────────────────────────────────────────────
vnet_config = {
  address_space = ["10.10.0.0/16"]
  dns_servers   = []

  subnets = [
    {
      name              = "snet-app"
      address_prefixes  = ["10.10.1.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
      delegations = [
        {
          name         = "container-apps-delegation"
          service_name = "Microsoft.App/environments"
          actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
        }
      ]
    },
    {
      name              = "snet-data"
      address_prefixes  = ["10.10.2.0/24"]
      service_endpoints = ["Microsoft.Sql", "Microsoft.Storage"]
    },
    {
      # All private endpoints land here
      name              = "snet-private-endpoints"
      address_prefixes  = ["10.10.10.0/24"]
      private_endpoint_network_policies = "Disabled"
    },
    {
      # Dedicated subnet for Flex Consumption (FC1) VNet integration.
      # FC1 requires Microsoft.App/environments delegation.
      name             = "snet-func-flex"
      address_prefixes = ["10.10.5.0/24"]
      delegations = [
        {
          name         = "func-flex-consumption-delegation"
          service_name = "Microsoft.App/environments"
          actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
        }
      ]
    },
    {
      # Dedicated subnet for App Service Web Apps (B1/P1v3).
      # Requires Microsoft.Web/serverFarms delegation for VNet integration.
      name             = "snet-web"
      address_prefixes = ["10.10.6.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
      delegations = [
        {
          name         = "app-service-delegation"
          service_name = "Microsoft.Web/serverFarms"
          actions      = ["Microsoft.Network/virtualNetworks/subnets/action"]
        }
      ]
    },
    {
      # Required name for Azure Bastion — /27 is the minimum
      name             = "AzureBastionSubnet"
      address_prefixes = ["10.10.255.0/27"]
    },

    # ── APIM REMOVED (DEV) — uncomment to re-enable snet-apim ──────────────────
    # {
    #   name              = "snet-apim"
    #   address_prefixes  = ["10.10.7.0/27"]
    #   service_endpoints = ["Microsoft.EventHub", "Microsoft.KeyVault", "Microsoft.ServiceBus", "Microsoft.Sql", "Microsoft.Storage", "Microsoft.AzureActiveDirectory"]
    # },

    {
      name              = "snet-agents"
      address_prefixes  = ["10.10.8.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
    }
  ]
}

# ── NSG ───────────────────────────────────────────────────────────────────────
nsg_config = {
  nsgs = [
    {
      name        = "nsg-app"
      subnet_name = "snet-app"
      rules = [
        { name = "allow-https-inbound", priority = 100,  direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443", source_address_prefix = "Internet", destination_address_prefix = "VirtualNetwork" },
        { name = "deny-all-inbound",    priority = 4096, direction = "Inbound", access = "Deny",  protocol = "*",   source_port_range = "*", destination_port_range = "*",   source_address_prefix = "*",        destination_address_prefix = "*" },
      ]
    },

    # ── APIM REMOVED (DEV) — uncomment to re-enable nsg-apim ────────────────────
    # {
    #   name        = "nsg-apim"
    #   subnet_name = "snet-apim"
    #   rules = [
    #     { name = "allow-apim-management",      priority = 100,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "3443", source_address_prefix = "ApiManagement",      destination_address_prefix = "VirtualNetwork" },
    #     { name = "allow-https-inbound",        priority = 110,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "Internet",            destination_address_prefix = "VirtualNetwork" },
    #     { name = "allow-azure-lb-probes-6390", priority = 120,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "6390", source_address_prefix = "AzureLoadBalancer",   destination_address_prefix = "VirtualNetwork" },
    #     { name = "allow-traffic-manager-443",  priority = 130,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "AzureTrafficManager", destination_address_prefix = "VirtualNetwork" },
    #     { name = "allow-client-http-inbound",  priority = 140,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80",   source_address_prefix = "Internet",            destination_address_prefix = "VirtualNetwork" },
    #     { name = "deny-all-inbound",           priority = 4096, direction = "Inbound",  access = "Deny",  protocol = "*",   source_port_range = "*", destination_port_range = "*",    source_address_prefix = "*",                   destination_address_prefix = "*" },
    #     { name = "allow-apim-sql-outbound",      priority = 200, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "1433", source_address_prefix = "VirtualNetwork", destination_address_prefix = "Sql" },
    #     { name = "allow-apim-storage-outbound",  priority = 210, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "VirtualNetwork", destination_address_prefix = "Storage" },
    #     { name = "allow-access-azure-key-vault", priority = 230, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "VirtualNetwork", destination_address_prefix = "AzureKeyVault" },
    #     { name = "publish-logs-metrics",         priority = 240, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "1886", source_address_prefix = "VirtualNetwork", destination_address_prefix = "AzureMonitor" },
    #     { name = "validation-management",        priority = 250, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80",   source_address_prefix = "VirtualNetwork", destination_address_prefix = "Internet" },
    #     { name = "publish-diag-https",           priority = 260, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "VirtualNetwork", destination_address_prefix = "AzureMonitor" },
    #   ]
    # }
  ]
}

# ── Key Vault ─────────────────────────────────────────────────────────────────
key_vault_config = {
  sku_name                      = "standard"  # available in Gov
  enable_rbac_authorization     = true
  purge_protection_enabled      = false       # true in prod
  soft_delete_retention_days    = 7
  public_network_access_enabled = true        # open in dev so Terraform runner can write secrets; false in prod
  network_acls                  = null
}

# ── Storage Account ───────────────────────────────────────────────────────────
storage_config = {
  name                     = "rpmdevstg"      # fixed name — override auto-generated name
  account_tier             = "Standard"
  account_replication_type = "LRS"            # GRS in prod
  account_kind             = "StorageV2"
  min_tls_version          = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = true      # false in prod
  enable_lock                     = true
  containers = [
    { name = "ingestion-payloads", access_type = "private" },  # raw ingestion uploads (docs, payloads)
  ]
  cors_rules = [
    {
      allowed_origins    = ["*"]
      allowed_methods    = ["GET", "PUT", "POST", "OPTIONS", "HEAD"]
      allowed_headers    = ["*"]
      exposed_headers    = ["*"]
      max_age_in_seconds = 3600
    }
  ]
}

# ── Container Registry ───────────────────────────────────────────────────────
acr_config = {
  sku                           = "Basic"     # Basic in dev (~$5/mo); Premium in prod (required for PE)
  admin_enabled                 = false       # use Managed Identity — no admin password
  public_network_access_enabled = true        # allow dev machines to push images; false in prod
  zone_redundancy_enabled       = false       # not needed in dev
  georeplications               = []
}

# ── Log Analytics ─────────────────────────────────────────────────────────────
log_analytics_config = {
  sku               = "PerGB2018"
  retention_in_days = 30                      # 90 in prod
}

# ── OpenAI (disabled in dev — values ready for when enabled) ──────────────────
openai_config = {
  sku_name                          = "S0"   # only tier in Gov
  public_network_access_enabled     = true
  outbound_network_access_restricted = false
  network_acls                      = null
  deployments = [
    {
      name          = "gpt-5-4-mini"
      model_name    = "gpt-5.4-mini"
      model_version = "2026-03-17"
      sku_name      = "GlobalStandard"
      capacity      = 10                      # 10K TPM
    },
    {
      name          = "text-embedding-3-small"
      model_name    = "text-embedding-3-small"
      model_version = "1"
      sku_name      = "Standard"
      capacity      = 20
    }
  ]
}

# ── AI Search (disabled in dev — values ready for when enabled) ───────────────
ai_search_config = {
  sku                           = "basic"     # basic in dev (cost saving); standard in demo/prod
  replica_count                 = 1
  partition_count               = 1
  public_network_access_enabled = true
  local_authentication_enabled  = false       # use Entra ID
}

# ── SQL Database (disabled in dev) ────────────────────────────────────────────
sql_config = {
  public_network_access_enabled = true  # no PE in dev
  # false = SQL auth ON, random password generated and stored in KV automatically
  # true  = Entra ID-only, no password, apps use Managed Identity
  enable_ad_auth_only           = false
  admin_login                   = "sqladmin"
  enable_lock                   = true
  aad_admin = {
    login_username = "rpm-dev-sql-admins"
    object_id      = "b2108f16-2783-4cb1-a1e6-599974e69106"
  }
  databases = [
    {
      name                        = "reference-payroll-model"
      sku_name                    = "GP_S_Gen5_2"  # serverless — auto-pauses in dev
      max_size_gb                 = 32
      retention_days              = 7
      min_capacity                = 0.5   # scale down to 0.5 vCore when idle (min for GP_S_Gen5_2)
      auto_pause_delay_in_minutes = 60    # pause after 60 min of zero connections → $0 compute while paused
    }
    # {
    #   name           = "rpm-knowledge"
    #   sku_name       = "GP_S_Gen5_2"
    #   max_size_gb    = 32
    #   retention_days = 7
    # }
  ]
}

# ── Cosmos DB (disabled in dev) ───────────────────────────────────────────────
cosmos_config = {
  public_network_access_enabled = true
  capabilities                  = ["EnableServerless"]
  enable_lock                   = true
  sql_databases = [
    {
      name       = "reference-payroll-model-db"
      serverless = true
      containers = [
        {
          name               = "ai-audit-log"
          partition_key_paths = ["/tenantId"]
          # Documents (items) written by app at runtime:
          #   - data-ingestion-audit-log
          #   - chat-message-audit-log
        },
        {
          name                  = "data-ingestion-audit-log"
          partition_key_paths   = ["/tenant_id"]
          partition_key_version = 2
        },
      ]
    }
  ]
}

# ── Service Bus (disabled in dev) ─────────────────────────────────────────────
service_bus_config = {
  sku                           = "Standard"   # no PE needed in dev; Standard is cheaper
  local_auth_enabled            = true         # allow keys in dev for quick testing
  public_network_access_enabled = true
  queues = [
    { name = "kb-data-ingestion", max_delivery_count = 10 },  # Knowledge Base ingestion pipeline trigger
  ]
  topics = []
}

# ── Container Apps (disabled in dev) ──────────────────────────────────────────
aca_config = {
  internal_load_balancer_enabled = false  # public in dev for easy testing
  apps = [
    {
      name          = "rpm-dev-api-app"
      image         = "rpmdevacr.azurecr.io/rpm-api:16"
      revision_mode = "Single"
      cpu           = 1.0
      memory        = "2.0Gi"
      min_replicas  = 0
      max_replicas  = 1
      ingress = {
        external_enabled = true
        target_port      = 8080
      }
      kv_secrets = [
        # KV secret refs commented — developer manages secrets from app config
        # { env_key = "Cosmos__PrimaryKey",          secret_name = "cosmos-primary-key" },
        # { env_key = "OpenAI__ApiKey",              secret_name = "openai-api-key" },
        # { env_key = "AiSearch__AdminKey",          secret_name = "ai-search-admin-key" },
        # { env_key = "AiSearch__QueryKey",          secret_name = "ai-search-query-key" },
        # { env_key = "ServiceBus__ConnString",      secret_name = "servicebus-connection-string" },
        # { env_key = "Storage__ConnString",         secret_name = "storage-connection-string" },
      ]
    }
  ]
}

# ── App Service Web Apps (BE APIs) ───────────────────────────────────────────
app_service_config = {
  plan_sku                      = "B1"    # Basic B1 — dev/test (~$13/mo); P1v3 in prod
  public_network_access_enabled = true    # open in dev; false + PE in UAT/Prod

  web_apps = [
    {
      name              = "rpm-dev-api-app"
      health_check_path = "/health"

      # Bootstrap image — CI/CD will push real ACR image after first apply
      # lifecycle ignore_changes on application_stack prevents Terraform reverting it
      docker_image_name   = "nginx:latest"
      docker_registry_url = "https://index.docker.io"

      app_settings = {
        "WEBSITES_PORT" = "8080"  # uncomment when switching to .NET container
      }

      kv_secrets = [
        # { env_key = "Cosmos__PrimaryKey",       secret_name = "cosmos-primary-key" },
        # { env_key = "OpenAI__ApiKey",           secret_name = "openai-api-key" },
        # { env_key = "AiSearch__AdminKey",       secret_name = "ai-search-admin-key" },
        # { env_key = "AiSearch__QueryKey",       secret_name = "ai-search-query-key" },
        # { env_key = "ServiceBus__ConnString",   secret_name = "servicebus-connection-string" },
        # { env_key = "Storage__ConnString",      secret_name = "storage-connection-string" },
        # { env_key = "SqlDb__ConnString",        secret_name = "sql-connstring-reference-payroll-model" },
      ]
    }
    # Add more web apps here as needed — they share the same B1 plan
    # { name = "rpm-dev-worker", dotnet_version = "9.0", kv_secrets = [...] }
  ]
}


# ── Flex Consumption Function Apps (FC1) ─────────────────────────────────────
flex_function_config = {
  public_network_access_enabled = true
  maximum_instance_count        = 10
  instance_memory_mb            = 2048
  function_apps = [
    # ── Active ────────────────────────────────────────────────────────────────
    {
      name            = "rpm-dev-ingestion-app"
      runtime_version = "3.11"
      # Durable Functions: orchestrates ingestion pipeline steps
      # (parse → AI enrichment → Cosmos write → Service Bus publish)
      # State checkpointed to storage — resumes on failure automatically.
      kv_secrets = [
        # ── Auto-managed secrets (Terraform owns values) ──────────────────────
        { env_key = "AZURE_SERVICE_BUS_CONNECTION_STRING", secret_name = "servicebus-connection-string" },
        { env_key = "AZURE_STORAGE_CONNECTION_STRING",     secret_name = "storage-connection-string" },
        { env_key = "AZURE_OPENAI_API_KEY",                secret_name = "foundry-api-key" },
        { env_key = "AZURE_FOUNDRY_API_KEY",               secret_name = "foundry-api-key" },
        { env_key = "AZURE_SEARCH_API_KEY",                secret_name = "ai-search-admin-key" },
        # { env_key = "AZURE_COSMOS_PRIMARY_KEY",            secret_name = "cosmos-primary-key" },
        { env_key = "COSMOS_ACCOUNT_KEY",                  secret_name = "cosmos-primary-key" },
        { env_key = "DATABASE_URL",                        secret_name = "sql-pyodbc-connstring-reference-payroll-model" },  # ODBC format for Python (pyodbc/SQLAlchemy)
        { env_key = "APPLICATIONINSIGHTS_CONNECTION_STRING", secret_name = "appinsights-connection-string" },
        # ── Function host storage (was previously set manually outside Terraform) ─
        { env_key = "AzureWebJobsStorage",                 secret_name = "storage-connection-string" },
        { env_key = "DEPLOYMENT_STORAGE_CONNECTION_STRING", secret_name = "storage-connection-string" },
        # ── Manual secrets (set real value in KV portal after deploy) ─────────
        { env_key = "AZURE_DOCUMENT_INTELLIGENCE_KEY",     secret_name = "doc-intelligence-key" },
        { env_key = "AZURE_LANGUAGE_KEY",                  secret_name = "language-service-key" },
      ]
    },
    # ── Kept for reference — remove after new apps verified ───────────────────
    # { name = "rpm-dev-content-fn", dotnet_version = "9.0" },
    # { name = "rpm-dev-rules-fn",   dotnet_version = "9.0" },
  ]
}

# ── API Management (disabled in dev) ──────────────────────────────────────────
apim_config = {
  publisher_name       = "RPM Platform"
  publisher_email      = "platform@example.com"  # TODO: replace
  sku_name             = "Developer_1"   # no SLA, ~$50/mo — dev only

  # EXTERNAL APIM MIGRATION: Step 3 — switched to External (subnet + NSG in place)
  # NOTE: in-place update (no destroy), takes 45-60 min for VNet injection
  # virtual_network_type = "None"
  virtual_network_type = "External"
}

# ── Static Web App ────────────────────────────────────────────────────────────
swa_config = {
  location = "eastus2"  # SWA not available in eastus — use eastus2
  sku_tier = "Standard"  # Gov requires Standard (Free not available in Gov)
  sku_size = "Standard"
}

# ── Front Door — Standard (dev/UAT)
# Serves the React SPA from Static Web App
# Routes: app.<domain> → SWA
front_door_config = {
  sku_name = "Standard_AzureFrontDoor"  # ~$35/mo base vs Premium ~$330/mo

  endpoints = [
    { name = "rpm-dev-fe" }
  ]

  origin_groups = [
    {
      name                          = "swa-origin-group"
      sample_size                   = 4
      successful_samples_required   = 3
      health_probe_path             = "/"
      health_probe_protocol         = "Https"
      health_probe_interval_seconds = 30

      origins = [
        {
          name               = "swa-origin"
          host_name          = "black-moss-0ad6a2a0f.7.azurestaticapps.net"
          https_port         = 443
          origin_host_header = "black-moss-0ad6a2a0f.7.azurestaticapps.net"
          priority           = 1
          weight             = 1000
          private_link       = null
        }
      ]
    }
  ]

  routes = [
    {
      name              = "swa-route"
      endpoint_name     = "rpm-dev-fe"
      origin_group_name = "swa-origin-group"
      origin_names      = ["swa-origin"]
      patterns_to_match = ["/*"]
      supported_protocols    = ["Http", "Https"]  # both required for https_redirect
      forwarding_protocol    = "HttpsOnly"
      https_redirect_enabled = true
      link_to_default_domain = true
    }
  ]
}

# ── Document Intelligence (disabled in dev) ───────────────────────────────────
doc_intelligence_config = {
  sku_name                      = "S0"
  public_network_access_enabled = true
}

# ── AI Foundry (AIServices — new Microsoft Foundry experience) ────────────────
foundry_config = {
  sku_name                      = "S0"
  public_network_access_enabled = true

  projects = [
    {
      name         = "rpm-dev-foundry-proj"
      display_name = "OneTouch Dev Project"
      description  = "AI Foundry project for OneTouch dev environment"
    }
  ]
}
