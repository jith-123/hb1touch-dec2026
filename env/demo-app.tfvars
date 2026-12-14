###############################################################################
# Demo — Non-Secret Application Environment Variables
#
# Usage:
#   terraform apply \
#     -var-file=env/demo.tfvars \
#     -var-file=env/demo-app.tfvars \
#     -var-file=env/demo-secrets.tfvars
###############################################################################

app_env_vars = {
  # ── Environment identity ───────────────────────────────────────────────────
  "ASPNETCORE_ENVIRONMENT"          = ""
  "App__Environment"                = "demo"

  # ── Service endpoints ──────────────────────────────────────────────────────
  # "OpenAI__Endpoint"                = "https://rpm-demo-oai.openai.azure.com"
  # "OpenAI__DeploymentName"          = "gpt-5-mini"
  # "OpenAI__EmbeddingDeployment"     = "text-embedding-3-large"

  # "AiSearch__Endpoint"              = "https://rpm-demo-srch.search.windows.net"
  # "AiSearch__IndexName"             = "rpm-knowledge"

  # "Cosmos__Endpoint"                = "https://rpm-demo-cosmos.documents.azure.com:443/"
  # "Cosmos__DatabaseName"            = "reference-payroll-model-db"

  # "ServiceBus__Namespace"           = "rpm-demo-sb.servicebus.windows.net"

  # "SqlDb__Server"                   = "rpm-demo-sql.database.windows.net"

  # "DocIntelligence__Endpoint"       = "https://rpm-demo-docint.cognitiveservices.azure.com"

  # ── Config ─────────────────────────────────────────────────────────────────
  # "Validation__ConfidenceThreshold" = "0.75"
  # "Validation__MaxRetries"          = "3"
  # "Validation__TimeoutSeconds"      = "30"

  # "Feature__EnableAiValidation"     = "true"
  # "Feature__EnableSmeApproval"      = "true"
  # "Feature__EnableAuditLog"         = "true"
}

# ── Flex Consumption Function App (Python) — Non-secret env vars ──────────────
# Kept separate from app_env_vars so .NET vars don't leak into Python apps.
# Secrets (keys) are wired via kv_secrets in demo.tfvars — not here.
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

  # ── Env-specific endpoints — fill after demo resources are provisioned ─────
  "AZURE_OPENAI_ENDPOINT"                  = "https://rpm-demo-foundry.cognitiveservices.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2023-05-15"
  "AZURE_FOUNDRY_ENDPOINT"                 = "https://rpm-demo-foundry.services.ai.azure.com/"
  "AZURE_SEARCH_ENDPOINT"                  = "https://rpm-demo-srch.search.windows.net"   # TODO: https://rpm-demo-srch.search.windows.net
  "AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT"   = "https://rpm-demo-docint.cognitiveservices.azure.com/"   # TODO: https://rpm-demo-docint.cognitiveservices.azure.com/
  "AZURE_LANGUAGE_ENDPOINT"                = ""   # set after Language service is provisioned

  # ── Cosmos DB ─────────────────────────────────────────────────────────────
  "COSMOS_ACCOUNT_ENDPOINT"               = "https://rpm-demo-cosmos-db.documents.azure.com:443/"
  "COSMOS_DATABASE_NAME"                  = "reference-payroll-model-db"
  "COSMOS_AUDIT_LOG_CONTAINER"            = "data-ingestion-audit-log"
}
