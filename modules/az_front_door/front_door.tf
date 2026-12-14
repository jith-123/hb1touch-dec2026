###############################################################################
# az_front_door — Azure Front Door (Standard / Premium)
#
# Gov Cloud: Azure Front Door Standard / Premium available in Azure Government.
# Note: If project moves to Gov and client requires FIPS 140-2 / IL4+, confirm
#   FD edge node locations support the required compliance level.
###############################################################################

resource "azurerm_cdn_frontdoor_profile" "afd" {
  name                = coalesce(var.front_door_config.name, "${var.project_name}-${var.environment}-afd")
  resource_group_name = var.resource_group_name
  sku_name            = var.front_door_config.sku_name  # "Standard_AzureFrontDoor" | "Premium_AzureFrontDoor"
  tags                = var.tags
}

resource "azurerm_cdn_frontdoor_endpoint" "ep" {
  for_each = { for ep in var.front_door_config.endpoints : ep.name => ep }

  name                     = each.value.name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.afd.id
  tags                     = var.tags
}

resource "azurerm_cdn_frontdoor_origin_group" "og" {
  for_each = { for og in var.front_door_config.origin_groups : og.name => og }

  name                     = each.value.name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.afd.id

  load_balancing {
    sample_size                 = each.value.sample_size
    successful_samples_required = each.value.successful_samples_required
  }

  health_probe {
    path                = each.value.health_probe_path
    protocol            = each.value.health_probe_protocol
    interval_in_seconds = each.value.health_probe_interval_seconds
  }
}

resource "azurerm_cdn_frontdoor_origin" "origin" {
  for_each = {
    for item in flatten([
      for og in var.front_door_config.origin_groups : [
        for o in og.origins : merge(o, { group_name = og.name })
      ]
    ]) : "${item.group_name}/${item.name}" => item
  }

  name                          = each.value.name
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.og[each.value.group_name].id
  host_name                     = each.value.host_name
  http_port                     = each.value.http_port
  https_port                    = each.value.https_port
  origin_host_header            = each.value.origin_host_header
  priority                      = each.value.priority
  weight                        = each.value.weight
  enabled                       = true
  certificate_name_check_enabled = true

  # Premium only: private link keeps origin internal (no public IP on backend)
  dynamic "private_link" {
    for_each = each.value.private_link != null ? [each.value.private_link] : []
    content {
      request_message        = "FrontDoor Private Link"
      target_type            = private_link.value.target_type
      location               = private_link.value.location
      private_link_target_id = private_link.value.private_link_target_id
    }
  }
}

resource "azurerm_cdn_frontdoor_route" "route" {
  for_each = {
    for r in var.front_door_config.routes : r.name => r
  }

  name                          = each.value.name
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.ep[each.value.endpoint_name].id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.og[each.value.origin_group_name].id
  cdn_frontdoor_origin_ids      = [for o in each.value.origin_names : azurerm_cdn_frontdoor_origin.origin["${each.value.origin_group_name}/${o}"].id]
  supported_protocols           = each.value.supported_protocols
  patterns_to_match             = each.value.patterns_to_match
  forwarding_protocol           = each.value.forwarding_protocol
  https_redirect_enabled        = each.value.https_redirect_enabled
  link_to_default_domain        = each.value.link_to_default_domain
  enabled                       = true
}
