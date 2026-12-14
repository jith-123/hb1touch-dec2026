###############################################################################
# Demo — Key Vault Secret Definitions  (Tier 3 — external/manual secrets only)
#
# Terraform auto-manages all Azure service keys in KV (OpenAI, AI Search,
# Cosmos, Storage, Service Bus, SQL connection strings, App Insights).
# Only add secrets here that come from OUTSIDE Azure.
#
# Usage:
#   terraform apply \
#     -var-file=env/demo.tfvars \
#     -var-file=env/demo-app.tfvars \
#     -var-file=env/demo-secrets.tfvars
###############################################################################

kv_secret_definitions = [
  {
    name        = "apim-subscription-key"
    placeholder = "REPLACE_ME"
    description = "APIM master subscription key — set from APIM portal after deploy"
  },
  {
    name        = "devops-agent-pat"
    placeholder = "PAT_TOKEN"
    description = "Azure DevOps PAT — Agent Pools: Read & Manage — replace with real PAT before VM deploy"
  },

  # ── Pipeline / BE App secrets (set manually in KV after first apply) ────────
  {
    name        = "RPM-AzureClientId"
    placeholder = "AzureClientId"
    description = "Service Principal / App Registration client ID used by BE pipeline"
  },
  {
    name        = "RPM-CosmosAccountKey"
    placeholder = "CosmosAccountKey"
    description = "Cosmos DB account primary key for BE app"
  },
  {
    name        = "RPM-SqlConnectionString"
    placeholder = "SqlConnectionString"
    description = "SQL Server connection string including password for BE app"
  },
  {
    name        = "RPM-AppInsightsConnectionString"
    placeholder = "AppInsightsConnString"
    description = "Application Insights connection string for BE app telemetry"
  },
  {
    name        = "RPM-ServiceBusConnectionString"
    placeholder = "ServiceBusConnectionString"
    description = "Service Bus connection string for BE app"
  },
  {
    name        = "RPM-BlobStorageConnectionString"
    placeholder = "BlobStorageConnectionString"
    description = "Blob Storage connection string for BE app"
  },
  {
    name        = "RPM-AiSearchApiKey"
    placeholder = "AiSearchApiKey"
    description = "AI Search API key for BE app"
  },

  # ── AI / Cognitive service keys ───────────────────────────────────────────
  # ── Python Flex Function — ODBC connection string ────────────────────────
  {
    name        = "sql-pyodbc-connstring-reference-payroll-model"
    placeholder = "REPLACE_WITH_PYODBC_CONNECTION_STRING"
    description = "ODBC connection string for Python Flex Function (pyodbc/SQLAlchemy) — Driver={ODBC Driver 18 for SQL Server};Server=tcp:<fqdn>,1433;Database=reference-payroll-model;Uid=sqladmin;Pwd=<pwd>;Encrypt=yes;TrustServerCertificate=no;Connection Timeout=30;"
  },

  {
    name        = "doc-intelligence-key"
    placeholder = "REPLACE_ME"
    description = "Document Intelligence primary key — set from Azure Portal after deploy (env var: AZURE_DOCUMENT_INTELLIGENCE_KEY)"
  },
  {
    name        = "language-service-key"
    placeholder = "REPLACE_ME"
    description = "Azure AI Language service primary key — set from Azure Portal after deploy (env var: AZURE_LANGUAGE_KEY)"
  },
]
