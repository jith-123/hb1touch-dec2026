#!/bin/bash
# run-agent-setup.sh — Manually trigger ADO agent installation on the VM
#
# Prerequisites:
#   - az CLI logged in: az login
#   - VM must be running: rpm-demo-agent-01-vm
#   - KV secret 'devops-agent-pat' must have a real PAT (not placeholder)
#
# Run from repo root or anywhere:
#   bash Terraform/scripts/run-agent-setup.sh
#
# Monitor progress after running:
#   az vm run-command invoke -g rpm-demo-rg -n rpm-demo-agent-01-vm \
#     --command-id RunShellScript --scripts "tail -100 /var/log/agent-setup.log"
#
# Check agent service status:
#   az vm run-command invoke -g rpm-demo-rg -n rpm-demo-agent-01-vm \
#     --command-id RunShellScript --scripts "systemctl status vsts.agent.* --no-pager"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

az vm run-command invoke \
  --resource-group rpm-demo-rg \
  --name rpm-demo-agent-01-vm \
  --command-id RunShellScript \
  --scripts "@${SCRIPT_DIR}/install-agent.sh"
