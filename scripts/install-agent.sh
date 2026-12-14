#!/bin/bash
###############################################################################
# install-agent.sh — Azure DevOps Self-Hosted Agent Bootstrap
#
# Runs as root via Azure Custom Script Extension on first VM boot.
#
# Installs:
#   - Azure CLI
#   - Docker CE
#   - .NET SDK 9.0
#   - Node.js 20 LTS + npm
#   - @azure/static-web-apps-cli (SWA deploy)
#   - Azure DevOps self-hosted agent (registered as systemd service)
#
# Variables injected by Terraform templatefile():
#   ado_org_url        — https://dev.azure.com/<org>
#   ado_pool_name      — Agent pool name in ADO
#   kv_name            — Key Vault name (PAT stored here)
#   kv_pat_secret_name — KV secret name (default: devops-agent-pat)
#   agent_name         — Display name in ADO agent pool
#   admin_username     — VM OS admin user (default: azureuser)
###############################################################################
set -euo pipefail

ADO_ORG_URL="https://dev.azure.com/Reference-Payroll-Model"
ADO_POOL="rpm-demo-agents"
KV_NAME="rpm-demo-kv"
PAT_SECRET="devops-agent-pat"
AGENT_NAME="rpm-demo-agent-01"
ADMIN_USER="azureuser"
AGENT_VERSION="5.275.0"
AGENT_DIR="/home/$ADMIN_USER/agent"
LOGFILE="/var/log/agent-setup.log"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOGFILE"; }

log "================================================================"
log "Starting Azure DevOps agent VM setup"
log "Org: $ADO_ORG_URL | Pool: $ADO_POOL | Agent: $AGENT_NAME"
log "================================================================"

# ── 1. System update ──────────────────────────────────────────────────────────
log "Step 1/9: Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get upgrade -y -qq

# ── 2. Azure CLI ──────────────────────────────────────────────────────────────
log "Step 2/9: Installing Azure CLI..."
if ! command -v az &>/dev/null; then
  curl -fsSL https://aka.ms/InstallAzureCLIDeb | bash
else
  log "Azure CLI $(az --version | head -1) already installed — skipping."
fi

# ── 3. Docker CE ──────────────────────────────────────────────────────────────
log "Step 3/9: Installing Docker CE..."
if ! command -v docker &>/dev/null; then
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | gpg --batch --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] \
https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    | tee /etc/apt/sources.list.d/docker.list > /dev/null
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  usermod -aG docker "$ADMIN_USER"
  systemctl enable docker
  systemctl start docker
  log "Docker $(docker --version) installed."
else
  log "Docker $(docker --version) already installed — skipping."
fi

# ── 4. .NET SDK 9.0 ───────────────────────────────────────────────────────────
log "Step 4/9: Installing .NET SDK 9.0..."
if ! command -v dotnet &>/dev/null; then
  wget -q https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb \
    -O /tmp/packages-microsoft-prod.deb
  dpkg -i /tmp/packages-microsoft-prod.deb
  apt-get update -qq
  apt-get install -y -qq dotnet-sdk-9.0
  log ".NET $(dotnet --version) installed."
else
  log ".NET $(dotnet --version) already installed — skipping."
fi

# ── 5. Node.js 20 LTS ─────────────────────────────────────────────────────────
log "Step 5/9: Installing Node.js 20 LTS..."
if ! command -v node &>/dev/null; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
  apt-get install -y -qq nodejs
  log "Node $(node --version) / npm $(npm --version) installed."
else
  log "Node $(node --version) / npm $(npm --version) already installed — skipping."
fi

# ── 6. Static Web Apps CLI ────────────────────────────────────────────────────
log "Step 6/9: Installing Azure Static Web Apps CLI..."
if ! command -v swa &>/dev/null; then
  npm install -g @azure/static-web-apps-cli --silent
  log "SWA CLI $(swa --version) installed."
else
  log "SWA CLI $(swa --version) already installed — skipping."
fi

# ── 7. Utility tools ──────────────────────────────────────────────────────────
log "Step 7/9: Installing utility tools (jq, git, unzip, curl, wget)..."
MISSING_TOOLS=()
for tool in jq git unzip curl wget; do
  command -v "$tool" &>/dev/null || MISSING_TOOLS+=("$tool")
done
if [[ ${#MISSING_TOOLS[@]} -gt 0 ]]; then
  apt-get install -y -qq "${MISSING_TOOLS[@]}"
  log "Installed: ${MISSING_TOOLS[*]}"
else
  log "All utility tools already installed — skipping."
fi

# ── 8. Fetch PAT from KV (needed for ADO API download + registration) ─────────
log "Step 8/9: Retrieving ADO PAT from Key Vault '$KV_NAME'..."
PAT=""
for i in $(seq 1 15); do
  log "Attempt $i/15: managed identity login..."
  if az login --identity --allow-no-subscriptions --output none 2>/dev/null; then
    PAT=$(az keyvault secret show \
      --vault-name "$KV_NAME" \
      --name "$PAT_SECRET" \
      --query value -o tsv 2>/dev/null || true)
    if [[ -n "$PAT" && "$PAT" != "PAT_TOKEN" && "$PAT" != "REPLACE_ME" ]]; then
      log "PAT retrieved successfully."
      break
    fi
    log "PAT is still a placeholder — KV secret not updated yet."
  fi
  if [[ $i -lt 15 ]]; then
    log "Waiting 30 seconds before retry..."
    sleep 30
  fi
done

if [[ -z "$PAT" || "$PAT" == "PAT_TOKEN" || "$PAT" == "REPLACE_ME" ]]; then
  log "ERROR: Could not retrieve a valid PAT from Key Vault. Exiting."
  exit 1
fi

# ── 9. Download + register ADO agent ──────────────────────────────────────────
log "Step 9/9: Setting up Azure DevOps agent..."
if [[ -f "$AGENT_DIR/config.sh" ]]; then
  log "ADO agent already extracted at $AGENT_DIR — skipping download."
else
  mkdir -p "$AGENT_DIR"

  # Try 1: ADO REST API (uses PAT — most reliable, no CDN dependency)
  log "Fetching agent download URL from ADO REST API..."
  ORG_NAME=$(echo "$ADO_ORG_URL" | sed 's|https://dev.azure.com/||')
  AGENT_DOWNLOAD_URL=$(curl -sf -u ":$PAT" \
    "https://dev.azure.com/${ORG_NAME}/_apis/distributedtask/packages/agent/linux-x64?top=1&api-version=7.1" \
    | jq -r '.value[0].downloadUrl' 2>/dev/null || true)

  if [[ -n "$AGENT_DOWNLOAD_URL" ]]; then
    log "Downloading agent from ADO API: $AGENT_DOWNLOAD_URL"
    curl -fsSL --retry 3 --retry-delay 10 --connect-timeout 30 --max-time 300 \
      -u ":$PAT" -o /tmp/vsts-agent.tar.gz "$AGENT_DOWNLOAD_URL"
  else
    # Try 2: Azure CDN
    AGENT_URL="https://download.agent.dev.azure.com/agent/$AGENT_VERSION/vsts-agent-linux-x64-$AGENT_VERSION.tar.gz"
    log "ADO API failed. Trying Azure CDN: $AGENT_URL"
    if ! curl -fsSL --retry 3 --retry-delay 15 --connect-timeout 30 --max-time 300 \
        -o /tmp/vsts-agent.tar.gz "$AGENT_URL"; then
      # Try 3: GitHub releases
      AGENT_URL_GH="https://vstsagentpackage.azureedge.net/agent/$AGENT_VERSION/vsts-agent-linux-x64-$AGENT_VERSION.tar.gz"
      log "CDN failed. Trying GitHub: $AGENT_URL_GH"
      curl -fsSL --retry 3 --retry-delay 15 --connect-timeout 30 --max-time 300 \
        -o /tmp/vsts-agent.tar.gz "$AGENT_URL_GH"
    fi
  fi

  tar xzf /tmp/vsts-agent.tar.gz -C "$AGENT_DIR"
  chown -R "$ADMIN_USER:$ADMIN_USER" "$AGENT_DIR"
  rm /tmp/vsts-agent.tar.gz
  log "ADO agent extracted to $AGENT_DIR"
fi

# Register agent with ADO
log "Registering agent '$AGENT_NAME' in pool '$ADO_POOL'..."
cd "$AGENT_DIR"
sudo -u "$ADMIN_USER" ./config.sh \
  --unattended \
  --url "$ADO_ORG_URL" \
  --auth pat \
  --token "$PAT" \
  --pool "$ADO_POOL" \
  --agent "$AGENT_NAME" \
  --acceptTeeEula

log "Installing agent as systemd service..."
./svc.sh install "$ADMIN_USER"
./svc.sh start

log "================================================================"
log "Agent setup complete. Agent '$AGENT_NAME' is online in pool '$ADO_POOL'."
log "================================================================"
