###############################################################################
# az_vm — Self-Hosted Azure DevOps Agent VM (Ubuntu 22.04 LTS)
#
# Architecture:
#   - Private NIC only (no public IP) — agent polls ADO outbound, no inbound needed
#   - System-Assigned Managed Identity — reads ADO PAT from Key Vault at install time
#   - SSH key auto-generated — private key stored in Key Vault (download to connect)
#   - Custom Script Extension — installs tooling + registers ADO agent on first boot
#
# Shell access (no public IP):
#   az vm run-command invoke \
#     -g <rg> -n <vm-name> \
#     --command-id RunShellScript \
#     --scripts "systemctl status vsts.agent.*"
#
# Tooling installed by install-agent.sh:
#   - Azure CLI, Docker CE, .NET SDK 9, Node.js 20 LTS, SWA CLI, jq, git
#   - Azure DevOps self-hosted agent registered as systemd service
#
# Pricing (Standard_B2as_v2, eastus, Linux):
#   VM compute  ~$35/mo
#   OS disk     ~$3/mo  (64 GB Standard SSD)
#   Total       ~$38/mo
###############################################################################

# SSH key pair — auto-generated, private key stored in Key Vault
resource "tls_private_key" "agent" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "azurerm_key_vault_secret" "agent_ssh_key" {
  name         = "${var.project_name}-${var.environment}-agent-${lookup(var.vm_config, "agent_name_suffix", "01")}-ssh-key"
  value        = tls_private_key.agent.private_key_pem
  key_vault_id = var.key_vault_id
  content_type = "SSH private key for ${var.project_name}-${var.environment}-agent-${lookup(var.vm_config, "agent_name_suffix", "01")}-vm"

  lifecycle {
    # Never overwrite once stored — prevents losing the private key on re-apply
    ignore_changes = [value]
  }
}

# Private NIC — snet-agents, no public IP
resource "azurerm_network_interface" "agent" {
  name                = "${var.project_name}-${var.environment}-agent-${lookup(var.vm_config, "agent_name_suffix", "01")}-nic"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }

  tags = var.tags
}

resource "azurerm_linux_virtual_machine" "agent" {
  name                            = "${var.project_name}-${var.environment}-agent-${lookup(var.vm_config, "agent_name_suffix", "01")}-vm"
  location                        = var.location
  resource_group_name             = var.resource_group_name
  size                            = var.vm_config.vm_size
  admin_username                  = var.vm_config.admin_username
  disable_password_authentication = true
  zone                            = lookup(var.vm_config, "zone", null)

  network_interface_ids = [azurerm_network_interface.agent.id]

  admin_ssh_key {
    username   = var.vm_config.admin_username
    public_key = tls_private_key.agent.public_key_openssh
  }

  identity {
    type = "SystemAssigned"  # used to read PAT from Key Vault at runtime
  }

  os_disk {
    name                 = "${var.project_name}-${var.environment}-agent-${lookup(var.vm_config, "agent_name_suffix", "01")}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  tags = var.tags
}

# Custom Script Extension — intentionally disabled.
# Azure DevOps PAT required at provisioning time cannot be stored in Terraform state.
# Run the agent setup manually after VM provisions using the script in scripts/:
#   az vm run-command invoke -g <rg> -n <vm-name> \
#     --command-id RunShellScript --scripts @scripts/install-agent.sh
#
# resource "azurerm_virtual_machine_extension" "agent_setup" {
#   name                 = "agent-setup"
#   virtual_machine_id   = azurerm_linux_virtual_machine.agent.id
#   publisher            = "Microsoft.Azure.Extensions"
#   type                 = "CustomScript"
#   type_handler_version = "2.1"
#
#   settings = jsonencode({
#     script = base64encode(templatefile("${path.module}/../../scripts/install-agent.sh", {
#       ado_org_url        = var.vm_config.ado_org_url
#       ado_pool_name      = var.vm_config.ado_pool_name
#       kv_name            = var.kv_name
#       kv_pat_secret_name = var.vm_config.kv_pat_secret_name
#       agent_name         = "${var.project_name}-${var.environment}-agent-${lookup(var.vm_config, "agent_name_suffix", "01")}"
#       admin_username     = var.vm_config.admin_username
#     }))
#   })
#
#   tags = var.tags
# }
