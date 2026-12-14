###############################################################################
# Dev — Non-Secret Application Environment Variables
#
# These are plain key=value settings injected into ALL Function Apps and
# Container Apps as environment variables. No secrets here.
#
# Usage (combine with other var-files):
#   terraform apply \
#     -var-file=env/dev.tfvars \
#     -var-file=env/dev-app.tfvars \
#     -var-file=env/dev-secrets.tfvars
#
# What goes here:
#   ✅ Feature flags / toggles
#   ✅ Service endpoint URLs (non-sensitive)
#   ✅ Database / container names
#   ✅ Config values (timeouts, retry counts, etc.)
#
# What does NOT go here:
#   ❌ API keys  → dev-secrets.tfvars
#   ❌ Connection strings → dev-secrets.tfvars
#   ❌ Passwords / tokens → dev-secrets.tfvars
###############################################################################

app_env_vars = {
  # ── Environment identity ───────────────────────────────────────────────────
  "ASPNETCORE_ENVIRONMENT"         = "dev"
  "App__Environment"               = "dev"

  # ── Remaining vars commented — developer manages config from app code ─────
  # "OpenAI__Endpoint"               = "https://rpm-dev-oai.openai.azure.com"
  # "OpenAI__DeploymentName"         = "gpt-4o"
  # "OpenAI__EmbeddingDeployment"    = "text-embedding-ada-002"

  # "AiSearch__Endpoint"             = "https://rpm-dev-srch.search.windows.net"
  # "AiSearch__IndexName"            = "rpm-knowledge"

  # "Cosmos__Endpoint"               = "https://rpm-dev-cosmos.documents.azure.com:443/"
  # "Cosmos__DatabaseName"           = "rpm-validation"

  # "ServiceBus__Namespace"          = "rpm-dev-sb.servicebus.windows.net"
  # "ServiceBus__SmeApprovalQueue"   = "sme-approval-queue"
  # "ServiceBus__ValidationQueue"    = "validation-results"

  # "SqlDb__Server"                  = "rpm-dev-sql.database.windows.net"
  # "SqlDb__RulesDatabase"           = "rpm-rules"
  # "SqlDb__KnowledgeDatabase"       = "rpm-knowledge"

  # "DocIntelligence__Endpoint"      = "https://rpm-dev-docint.cognitiveservices.azure.com"

  # "Validation__ConfidenceThreshold" = "0.75"
  # "Validation__MaxRetries"          = "3"
  # "Validation__TimeoutSeconds"      = "30"

  # "Feature__EnableAiValidation"    = "true"
  # "Feature__EnableSmeApproval"     = "true"
  # "Feature__EnableAuditLog"        = "true"
}

# ── Flex Consumption Function App (Python) — Non-secret env vars ──────────────
# Kept separate from app_env_vars so .NET vars don't leak into Python apps.
# Secrets (keys) are wired via kv_secrets in dev.tfvars — not here.
flex_app_env_vars = {
  # ── Function runtime ──────────────────────────────────────────────────────
  "AzureWebJobsFeatureFlags"          = "EnableWorkerIndexing"

  # ── Service Bus ───────────────────────────────────────────────────────────
  "SERVICE_BUS_INGESTION_QUEUE"       = "kb-data-ingestion"

  # ── Pipeline flags ────────────────────────────────────────────────────────
  "PIPELINE_USE_STUBS"                = "false"
  "GUARDRAIL_BLOCK_ON_INJECTION"      = "true"

  # ── Chunking config ───────────────────────────────────────────────────────
  "CHUNK_SIZE_TOKENS"                 = "600"
  "CHUNK_OVERLAP_TOKENS"              = "100"
  "MIN_CHUNK_TOKENS"                  = "400"
  "MAX_CHUNK_TOKENS"                  = "800"
  "MAX_FILE_SIZE_BYTES"               = "52428800"

  # ── Embedding config ──────────────────────────────────────────────────────
  "EMBEDDING_MODEL"                   = "text-embedding-3-small"
  "EMBEDDING_DIMENSIONS"              = "1536"
  "EMBED_BATCH_SIZE"                  = "16"

  # ── AI Search config ──────────────────────────────────────────────────────
  "INDEX_UPSERT_BATCH_SIZE"           = "100"
  "AZURE_SEARCH_INDEX_NAME_ANSWERS"   = "idx-answers"
  "AZURE_SEARCH_INDEX_NAME_RULES"     = "idx-rules"

  # ── OpenAI config ─────────────────────────────────────────────────────────
  "AZURE_OPENAI_API_VERSION"          = "2024-02-01"
  "AZURE_OPENAI_EMBEDDING_DEPLOYMENT" = "text-embedding-3-small"
  "AZURE_OPENAI_CHAT_DEPLOYMENT"      = "gpt-5.4-mini"
  "LLM_RULE_CONFIDENCE_THRESHOLD"     = "0.75"
  "RAG_REQUIRE_PII_MASKED"            = "true"

  # ── Storage ───────────────────────────────────────────────────────────────
  "AZURE_INTERMEDIATE_CONTAINER"      = "ingestion-payloads"

  # ── Env-specific endpoints (URLs — not secrets) ───────────────────────────
  "AZURE_OPENAI_ENDPOINT"                  = "https://rpm-dev-foundry.cognitiveservices.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2023-05-15"
  "AZURE_FOUNDRY_ENDPOINT"                 = "https://rpm-dev-foundry.services.ai.azure.com/"
  # "AZURE_SEARCH_ENDPOINT"                  = "https://rpm-dev-srch.search.windows.net"
  "AZURE_SEARCH_ENDPOINT"                  = "https://rpm-tst-srch.search.windows.net"
  "AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT"   = "https://rpm-dev-docint.cognitiveservices.azure.com/"
  "AZURE_LANGUAGE_ENDPOINT"                = ""   # set after Language service is provisioned

  # ── Cosmos DB ─────────────────────────────────────────────────────────────
  "COSMOS_ACCOUNT_ENDPOINT"               = "https://rpm-dev-cosmos-db.documents.azure.com:443/"
  "COSMOS_DATABASE_NAME"                  = "reference-payroll-model-db"
  "COSMOS_AUDIT_LOG_CONTAINER"            = "data-ingestion-audit-log"
}
