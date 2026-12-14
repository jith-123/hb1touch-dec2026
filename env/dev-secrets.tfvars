###############################################################################
# Dev — Key Vault Secret Definitions  (Tier 3 — external/manual secrets only)
#
# ONLY put secrets here that Terraform cannot auto-generate because they
# come from OUTSIDE Azure (third-party APIs, external systems).
#
# Terraform auto-manages in KV (DO NOT add these here — they are written
# directly from resource outputs):
#   sql-admin-password          ← random_password
#   sql-connstring-<db>         ← built from SQL FQDN + password
#   storage-connection-string   ← primary_connection_string
#   servicebus-connection-string← primary_connection_string
#   cosmos-primary-key          ← primary_key
#   openai-api-key              ← primary_access_key
#   ai-search-admin-key         ← primary_key
#   ai-search-query-key         ← secondary_key
#
# Usage:
#   terraform apply \
#     -var-file=env/dev.tfvars \
#     -var-file=env/dev-app.tfvars \
#     -var-file=env/dev-secrets.tfvars
###############################################################################

kv_secret_definitions = [
  # ── APIM subscription key ──────────────────────────────────────────────────
  # APIM does not expose subscription keys as Terraform outputs.
  # Set the real value in KV after deploy from APIM portal → Subscriptions.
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
    description = "Service Bus connection string for BE app telemetry"
  },

    {
    name        = "RPM-BlobStorageConnectionString"
    placeholder = "BlobStorageConnectionString"
    description = "Blob Storage connection string for BE app telemetry"
  },

    {
    name        = "RPM-AiSearchApiKey"
    placeholder = "AiSearchApiKey"
    description = "AI Search API key for BE app telemetry"
  },



  # ── Python Flex Function — ODBC connection string ────────────────────────
  {
    name        = "sql-pyodbc-connstring-reference-payroll-model"
    placeholder = "REPLACE_WITH_PYODBC_CONNECTION_STRING"
    description = "ODBC connection string for Python Flex Function (pyodbc/SQLAlchemy) — Driver={ODBC Driver 18 for SQL Server};Server=tcp:<fqdn>,1433;Database=reference-payroll-model;Uid=sqladmin;Pwd=<pwd>;Encrypt=yes;TrustServerCertificate=no;Connection Timeout=30;"
  },

  # ── AI / Cognitive service keys ───────────────────────────────────────────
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

