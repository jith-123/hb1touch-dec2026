###############################################################################
# Demo Environment Variable Values
#
# Usage:
#   terraform init  -backend-config=backend/demo.hcl
#   terraform plan  -var-file=env/demo.tfvars -var-file=env/demo-app.tfvars -var-file=env/demo-secrets.tfvars
#   terraform apply -var-file=env/demo.tfvars -var-file=env/demo-app.tfvars -var-file=env/demo-secrets.tfvars
#
# Flags intentionally OFF for initial apply (enable incrementally):
#   enable_container_apps   = false  — Web App is the target runtime
#   enable_app_service      = true   — nginx bootstrap enabled
#   enable_api_management   = true   — Developer_1 External, snet-apim added
#   enable_front_door       = false  — enable after SWA is deployed
#   enable_ml_workspace     = false  — not needed for Demo
#   enable_private_endpoints = false — enable after all resources stable
#   enable_acr_pe           = false  — goes with PE flag
###############################################################################

# ── Cloud ─────────────────────────────────────────────────────────────────────
azure_environment = "public"
subscription_id   = "c55156e3-2d3e-4dbf-8372-d6577aa36e8b"
tenant_id         = "dcbac101-5633-449c-94e2-3f4f250d0e80"

# ── Project / Environment ─────────────────────────────────────────────────────
project_name = "rpm"
environment  = "demo"
location     = "eastus"
cost_center  = "cc-demo-001"

# ── Tags ──────────────────────────────────────────────────────────────────────
default_tags = {
  owner       = "platform-team"
  team        = "devops"
  environment = "demo"
  repo        = "rpm-0.5"
}

# ── Feature Flags ─────────────────────────────────────────────────────────────
features = {
  enable_resource_group     = true
  enable_vnet               = true
  enable_nsg                = true
  enable_log_analytics      = true
  enable_app_insights       = true
  enable_key_vault          = true
  enable_storage_account    = true
  enable_container_registry = true
  enable_acr_pe                    = false  # Basic SKU — PE requires Premium SKU
  enable_service_bus_pe            = false  # Standard SKU — PE requires Premium
  enable_ai_search_pe              = false  # Foundry account has no VNet injection — PE blocks prompt agents (Capability Host required for Standard Agent)
  enable_openai_pe                 = false  # public access in demo — enable in prod
  enable_document_intelligence_pe  = false  # public access in demo — enable in prod
  enable_ai_foundry_pe             = false  # public access in demo — enable in prod

  enable_private_endpoints  = true   # enabled — PE pass

  enable_sql_database       = true
  enable_cosmos_db          = true
  enable_service_bus        = true

  enable_openai                = true
  enable_ai_search             = true
  enable_document_intelligence = true
  enable_ai_foundry            = true

  enable_container_apps    = false  # Web App is the target runtime
  enable_function_app_flex = true
  enable_app_service       = true   # nginx bootstrap — B1 plan

  enable_api_management    = true   # re-enabling — failed APIM deleted, NSG LB probe rule in place
  enable_static_web_app    = true
  enable_front_door        = true   # SWA deployed — enabling FD

  enable_vm = true    # self-hosted ADO agent
}

# ── Virtual Network ───────────────────────────────────────────────────────────
vnet_config = {
  address_space = ["10.20.0.0/16"]
  dns_servers   = []

  subnets = [
    {
      name              = "snet-app"
      address_prefixes  = ["10.20.1.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
      delegations = [
        { name = "app-service-delegation", service_name = "Microsoft.Web/serverFarms" }
      ]
    },
    {
      name              = "snet-data"
      address_prefixes  = ["10.20.2.0/24"]
      service_endpoints = ["Microsoft.Sql", "Microsoft.Storage"]
    },
    {
      name              = "snet-func-flex"
      address_prefixes  = ["10.20.6.0/24"]
      service_endpoints = ["Microsoft.Storage"]
      delegations = [
        { name = "func-flex-delegation", service_name = "Microsoft.App/environments" }
      ]
    },
    {
      name              = "snet-web"
      address_prefixes  = ["10.20.7.0/24"]
      service_endpoints = ["Microsoft.Sql", "Microsoft.Storage"]
      delegations = [
        { name = "web-delegation", service_name = "Microsoft.Web/serverFarms" }
      ]
    },
    {
      name             = "snet-apim"
      address_prefixes  = ["10.20.4.0/27"]   # /27 = 32 IPs — APIM minimum requirement
      service_endpoints = ["Microsoft.EventHub", "Microsoft.KeyVault", "Microsoft.ServiceBus", "Microsoft.Sql", "Microsoft.Storage", "Microsoft.AzureActiveDirectory"]
    },
    {
      name              = "snet-agents"
      address_prefixes  = ["10.20.8.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
    },
    {
      name              = "snet-private-endpoints"
      address_prefixes  = ["10.20.10.0/24"]
      private_endpoint_network_policies = "Disabled"
    },
    {
      name             = "AzureBastionSubnet"
      address_prefixes = ["10.20.255.0/27"]
    }
  ]
}

# ── NSG ───────────────────────────────────────────────────────────────────────
nsg_config = {
  nsgs = [
    {
      name        = "nsg-apim"
      subnet_name = "snet-apim"
      rules = [
        # ── Inbound ──────────────────────────────────────────────────────────
        { name = "allow-apim-management",     priority = 100,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "3443", source_address_prefix = "ApiManagement",      destination_address_prefix = "VirtualNetwork" },
        { name = "allow-https-inbound",       priority = 110,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "Internet",            destination_address_prefix = "VirtualNetwork" },
        { name = "allow-azure-lb-probes-6390",priority = 120,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "6390", source_address_prefix = "AzureLoadBalancer",   destination_address_prefix = "VirtualNetwork" },
        { name = "allow-traffic-manager-443", priority = 130,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "AzureTrafficManager", destination_address_prefix = "VirtualNetwork" },
        { name = "allow-client-http-inbound", priority = 140,  direction = "Inbound",  access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80",   source_address_prefix = "Internet",            destination_address_prefix = "VirtualNetwork" },
        { name = "deny-all-inbound",          priority = 4096, direction = "Inbound",  access = "Deny",  protocol = "*",   source_port_range = "*", destination_port_range = "*",    source_address_prefix = "*",                   destination_address_prefix = "*" },
        # ── Outbound ─────────────────────────────────────────────────────────
        { name = "allow-apim-sql-outbound",       priority = 200, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "1433", source_address_prefix = "VirtualNetwork", destination_address_prefix = "Sql" },
        { name = "allow-apim-storage-outbound",   priority = 210, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "VirtualNetwork", destination_address_prefix = "Storage" },
        { name = "allow-access-azure-key-vault",  priority = 230, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "VirtualNetwork", destination_address_prefix = "AzureKeyVault" },
        { name = "publish-logs-metrics",          priority = 240, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "1886", source_address_prefix = "VirtualNetwork", destination_address_prefix = "AzureMonitor" },
        { name = "validation-management",         priority = 250, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80",   source_address_prefix = "VirtualNetwork", destination_address_prefix = "Internet" },
        { name = "publish-diag-https",            priority = 260, direction = "Outbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443",  source_address_prefix = "VirtualNetwork", destination_address_prefix = "AzureMonitor" },
      ]
    },
    {
      name        = "nsg-app"
      subnet_name = "snet-app"
      rules = [
        { name = "allow-https-inbound", priority = 100,  direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "443", source_address_prefix = "Internet", destination_address_prefix = "VirtualNetwork" },
        { name = "deny-all-inbound",    priority = 4096, direction = "Inbound", access = "Deny",  protocol = "*",   source_port_range = "*", destination_port_range = "*",   source_address_prefix = "*",        destination_address_prefix = "*" },
      ]
    }
  ]
}

# ── Log Analytics ─────────────────────────────────────────────────────────────
log_analytics_config = {
  sku               = "PerGB2018"
  retention_in_days = 30
}

# ── Key Vault ─────────────────────────────────────────────────────────────────
key_vault_config = {
  sku_name                      = "standard"
  enable_rbac_authorization     = true
  purge_protection_enabled      = false       # false in demo — allows destroy
  soft_delete_retention_days    = 7
  public_network_access_enabled = true        # open in demo; false + PE later
  network_acls = {
    default_action             = "Allow"
    bypass                     = "AzureServices"
    ip_rules                   = []
    virtual_network_subnet_ids = []
  }
}

# ── Storage Account ───────────────────────────────────────────────────────────
storage_config = {
  name                     = "rpmdemostg"
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  min_tls_version          = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = true      # open in demo; false + PE later
  enable_lock                     = false
  containers = [
    { name = "ingestion-payloads", access_type = "private" }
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

# ── Container Registry ────────────────────────────────────────────────────────
acr_config = {
  sku                           = "Basic"
  admin_enabled                 = false
  public_network_access_enabled = true        # open for CI/CD pushes; PE later
  zone_redundancy_enabled       = false
  georeplications               = []
}

# ── OpenAI ────────────────────────────────────────────────────────────────────
openai_config = {
  sku_name                           = "S0"
  public_network_access_enabled      = true
  outbound_network_access_restricted = false
  network_acls = {
    default_action        = "Allow"
    ip_rules              = []
    virtual_network_rules = []
  }
  deployments = [
    {
      name          = "gpt-5-4-mini"
      model_name    = "gpt-5.4-mini"
      model_version = "2026-03-17"
      sku_name      = "GlobalStandard"
      capacity      = 10
    },
    {
      name          = "text-embedding-3-small"
      model_name    = "text-embedding-3-small"
      model_version = "1"
      sku_name      = "Standard"
      capacity      = 10
    }
  ]
}

# ── AI Search ─────────────────────────────────────────────────────────────────
ai_search_config = {
  sku                           = "standard"
  replica_count                 = 1
  partition_count               = 1
  public_network_access_enabled = true
  local_authentication_enabled  = false
}

# ── Document Intelligence ─────────────────────────────────────────────────────
doc_intelligence_config = {
  sku_name                      = "S0"
  public_network_access_enabled = true
}

# ── AI Foundry ────────────────────────────────────────────────────────────────
foundry_config = {
  sku_name                      = "S0"
  public_network_access_enabled = true
  projects = [
    { name = "rpm-demo-foundry-proj" }
  ]
}

# ── SQL Database ──────────────────────────────────────────────────────────────
sql_config = {
  public_network_access_enabled = true        # open in demo; false + PE later
  enable_ad_auth_only           = false        # SQL auth ON — password auto-generated → KV
  admin_login                   = "sqladmin"
  enable_lock                   = false
  aad_admin = {
    login_username = "rpm-dev-sql-admins"
    object_id      = "b2108f16-2783-4cb1-a1e6-599974e69106"
  }
  databases = [
    {
      name                        = "reference-payroll-model"
      sku_name                    = "GP_S_Gen5_2"
      max_size_gb                 = 32
      zone_redundant              = false
      retention_days              = 7
      auto_pause_delay_in_minutes = 60
      min_capacity                = 0.5
      collation                   = "SQL_Latin1_General_CP1_CI_AS"
    }
  ]
  sql_databases = [
    {
      name                        = "reference-payroll-model"
      sku_name                    = "GP_S_Gen5_2"
      max_size_gb                 = 32
      zone_redundant              = false
      retention_days              = 7
      auto_pause_delay_in_minutes = 60
      min_capacity                = 0.5
      collation                   = "SQL_Latin1_General_CP1_CI_AS"
    }
  ]
}

# ── Cosmos DB ─────────────────────────────────────────────────────────────────
cosmos_config = {
  public_network_access_enabled = true
  local_authentication_disabled = false
  zone_redundant                = false
  capabilities                  = ["EnableServerless"]
  enable_lock                   = false
  sql_databases = [
    {
      name       = "reference-payroll-model-db"
      serverless = true
      throughput = null
      containers = [
        { name = "ai-audit-log",               partition_key_paths = ["/tenantId"], serverless = true, throughput = null },
        { name = "data-ingestion-audit-log",   partition_key_paths = ["/tenant_id"], partition_key_version = 2, serverless = true, throughput = null },
      ]
    }
  ]
}

# ── Service Bus ───────────────────────────────────────────────────────────────
service_bus_config = {
  sku                           = "Standard"
  capacity                      = 0
  local_auth_enabled            = true
  public_network_access_enabled = true
  queues = [
    { name = "kb-data-ingestion", max_delivery_count = 10, dead_lettering_on_message_expiration = true }
  ]
  topics = []
}

# ── Flex Consumption Function Apps (FC1) ──────────────────────────────────────
flex_function_config = {
  public_network_access_enabled = true   # set false after PE is verified working
  maximum_instance_count        = 10
  instance_memory_mb            = 2048
  function_apps = [
    {
      name            = "rpm-demo-ingestion-app"
      runtime_version = "3.11"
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
    }
  ]
}

# ── App Service Web Apps (disabled — enable after CI/CD push) ─────────────────
app_service_config = {
  plan_sku                      = "B1"
  public_network_access_enabled = true   # set false after PE is verified working

  web_apps = [
    {
      name              = "rpm-demo-api-app"
      health_check_path = "/health"    # real app deployed via CI/CD pipeline

      docker_image_name   = "nginx:latest"   # bootstrap only — CI/CD manages actual image (ignored by lifecycle)
      docker_registry_url = "https://index.docker.io"

      app_settings = {
        "WEBSITES_PORT" = "8080"  # .NET container listens on 8080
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
  ]
}

# ── Container Apps (disabled) ─────────────────────────────────────────────────
aca_config = {
  internal_load_balancer_enabled = false
  apps = []
}

# ── API Management (Developer_1 External — VNet-injected, public gateway) ────────
apim_config = {
  publisher_name       = "RPM Platform"
  publisher_email      = "abhijitg@harbingergroup.com"
  sku_name             = "Developer_1"        # ~$50/mo — no SLA; upgrade to Standard_1 + App GW for prod
  virtual_network_type = "External"           # public gateway IP + VNet-injected → reaches Web App PE
}

# ── Static Web App ────────────────────────────────────────────────────────────
swa_config = {
  location = "eastus2"  # SWA not available in eastus — use eastus2
  sku_tier = "Standard"
  sku_size = "Standard"
}

# ── Front Door (disabled — enable after SWA deployed) ─────────────────────────
front_door_config = {
  sku_name = "Standard_AzureFrontDoor"

  endpoints = [
    { name = "rpm-demo-fe" }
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
          host_name          = "thankful-desert-0254f800f.7.azurestaticapps.net"
          origin_host_header = "thankful-desert-0254f800f.7.azurestaticapps.net"
          https_port         = 443
          priority           = 1
          weight             = 1000
          private_link       = null
        }
      ]
    }
  ]

  routes = [
    {
      name                   = "swa-route"
      endpoint_name          = "rpm-demo-fe"
      origin_group_name      = "swa-origin-group"
      origin_names           = ["swa-origin"]
      supported_protocols    = ["Http", "Https"]
      patterns_to_match      = ["/*"]
      forwarding_protocol    = "HttpsOnly"
      https_redirect_enabled = true
      link_to_default_domain = true
    }
  ]
}

# ── Self-Hosted ADO Agent VMs ────────────────────────────────────────────────────────────────────────────
# List — add a new entry to provision additional agent VMs (no main.tf changes needed)
vm_config = [
  {
    agent_name_suffix  = "01"                     # → rpm-demo-agent-01-vm
    vm_size            = "Standard_D2alds_v7"        # AMD variant — $69.50/mo vs $101.47 (Intel D2lds_v7)
    # vm_size          = "Standard_D2lds_v7"         # 2 vCPU, 4 GB RAM, 110 GB NVMe — Intel, eastus Zone 1
    zone               = "1"                         # verify D2alds_v7 availability in Zone 1 after plan
    admin_username     = "azureuser"
    ado_org_url        = "https://dev.azure.com/Reference-Payroll-Model"  # ← update before enabling
    ado_pool_name      = "rpm-demo-agents"          # create this pool in ADO first
    kv_pat_secret_name = "devops-agent-pat"
  },
  # ── Add a second agent by uncommenting below ────────────────────────────────────────────────
  # {
  #   agent_name_suffix  = "02"                   # → rpm-demo-agent-02-vm
  #   vm_size            = "Standard_B2as_v2"
  #   admin_username     = "azureuser"
  #   ado_org_url        = "https://dev.azure.com/REPLACE_YOUR_ORG"
  #   ado_pool_name      = "rpm-demo-agents"
  #   kv_pat_secret_name = "devops-agent-pat"
  # },
]
