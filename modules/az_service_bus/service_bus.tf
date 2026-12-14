###############################################################################
# az_service_bus — Azure Service Bus Namespace + Queues/Topics (dynamic)
#
# Gov Cloud: Standard + Premium SKUs available in usgovvirginia.
#   Premium required for: private endpoints, dedicated capacity, VNET rules.
#   Auth: Entra ID RBAC — local_auth_enabled = false in prod.
#   Private Endpoint: Caller creates PE via az_private_endpoint module.
#
# Usage: Gate 3 (Two-SME workflow routing via Durable Functions + Logic Apps).
###############################################################################

resource "azurerm_servicebus_namespace" "ns" {
  name                         = coalesce(var.service_bus_config.name, "${var.project_name}-${var.environment}-servicebus")
  location                     = var.location
  resource_group_name          = var.resource_group_name
  sku                          = var.service_bus_config.sku  # Premium in prod (PE requires Premium)
  capacity                     = var.service_bus_config.sku == "Premium" ? var.service_bus_config.capacity : 0
  premium_messaging_partitions = var.service_bus_config.sku == "Premium" ? var.service_bus_config.premium_messaging_partitions : 0
  local_auth_enabled           = var.service_bus_config.local_auth_enabled
  public_network_access_enabled = var.service_bus_config.public_network_access_enabled
  minimum_tls_version          = "1.2"

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# ── Queues (dynamic) ──────────────────────────────────────────────────────────
resource "azurerm_servicebus_queue" "queue" {
  for_each = { for q in var.service_bus_config.queues : q.name => q }

  name         = each.value.name
  namespace_id = azurerm_servicebus_namespace.ns.id

  max_delivery_count                  = each.value.max_delivery_count
  lock_duration                       = each.value.lock_duration
  default_message_ttl                 = each.value.default_message_ttl
  dead_lettering_on_message_expiration = each.value.dead_lettering_on_message_expiration
  requires_session                    = each.value.requires_session
}

# ── Topics (dynamic) ──────────────────────────────────────────────────────────
resource "azurerm_servicebus_topic" "topic" {
  for_each = { for t in var.service_bus_config.topics : t.name => t }

  name                = each.value.name
  namespace_id        = azurerm_servicebus_namespace.ns.id
  default_message_ttl = each.value.default_message_ttl
}

# ── Subscriptions per topic (dynamic) ─────────────────────────────────────────
resource "azurerm_servicebus_subscription" "sub" {
  for_each = {
    for item in flatten([
      for t in var.service_bus_config.topics : [
        for s in t.subscriptions : merge(s, { topic_name = t.name })
      ]
    ]) : "${item.topic_name}/${item.name}" => item
  }

  name               = each.value.name
  topic_id           = azurerm_servicebus_topic.topic[each.value.topic_name].id
  max_delivery_count = each.value.max_delivery_count
  lock_duration      = each.value.lock_duration
}
