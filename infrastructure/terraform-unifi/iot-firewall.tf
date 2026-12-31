locals {
  iot_peers = merge(
    { for name, zone in data.unifi_firewall_zone.capi_lab_peer : name => zone.id },
    {
      Talos                  = unifi_firewall_zone.talos.id
      "CAPI Lab"             = unifi_firewall_zone.capi_lab.id
      "Tailscale API Router" = unifi_firewall_zone.tailscale_api_router.id
    },
  )

  iot_pairs = var.iot_network_enabled ? merge(
    { for name, id in local.iot_peers : "to-${name}" => {
      source = unifi_firewall_zone.iot[0].id, destination = id
    } },
    { for name, id in local.iot_peers : "from-${name}" => {
      source = id, destination = unifi_firewall_zone.iot[0].id
    } },
  ) : {}

  iot_hue_clients = [for ip in var.iot_hue_client_ips : "${ip}/32"]
  iot_allows = {
    for name, rule in {
      "DHCP requests"   = { pair = "to-Gateway", protocol = "udp", source = null, source_port = "68", destination = null, port = "67", reply = false }
      "DHCP replies"    = { pair = "from-Gateway", protocol = "udp", source = ["${local.iot_gateway_ip}/32"], source_port = "67", destination = null, port = "68", reply = false }
      "DNS requests"    = { pair = "to-Gateway", protocol = "tcp_udp", source = [local.iot_subnet], source_port = null, destination = ["${local.iot_gateway_ip}/32"], port = "53", reply = false }
      "DNS replies"     = { pair = "from-Gateway", protocol = "tcp_udp", source = ["${local.iot_gateway_ip}/32"], source_port = "53", destination = [local.iot_subnet], port = null, reply = true }
      "Hue web"         = { pair = "to-External", protocol = "tcp", source = [local.iot_hue_cidr], source_port = null, destination = null, port = "80,443", reply = false }
      "Hue NTP"         = { pair = "to-External", protocol = "udp", source = [local.iot_hue_cidr], source_port = null, destination = null, port = "123", reply = false }
      "WAN replies"     = { pair = "from-External", protocol = "all", source = null, source_port = null, destination = [local.iot_hue_cidr], port = null, reply = true }
      "Hue API"         = { pair = "from-Internal", protocol = "tcp", source = local.iot_hue_clients, source_port = null, destination = [local.iot_hue_cidr], port = "443", reply = false }
      "Hue API replies" = { pair = "to-Internal", protocol = "tcp", source = [local.iot_hue_cidr], source_port = "443", destination = local.iot_hue_clients, port = null, reply = true }
    } : name => rule
    # An empty address list must not become an unrestricted match.
    if var.iot_network_enabled && alltrue([for ips in [rule.source, rule.destination] : ips == null ? true : length(ips) > 0])
  }
}

resource "unifi_firewall_policy" "iot_allow" {
  provider = unifi
  # The keys are policy names only; static host inputs stay sensitive.
  for_each              = { for name in nonsensitive(keys(local.iot_allows)) : name => local.iot_allows[name] }
  name                  = "IoT: allow ${each.key}"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = each.value.protocol
  connection_state_type = each.value.reply ? "CUSTOM" : "ALL"
  connection_states     = each.value.reply ? ["ESTABLISHED", "RELATED"] : []
  create_allow_respond  = false
  source = {
    zone_id            = local.iot_pairs[each.value.pair].source
    matching_target    = each.value.source == null ? "ANY" : "IP"
    ips                = each.value.source
    port_matching_type = each.value.source_port == null ? "ANY" : "SPECIFIC"
    port               = each.value.source_port
  }
  destination = {
    zone_id            = local.iot_pairs[each.value.pair].destination
    matching_target    = each.value.destination == null ? "ANY" : "IP"
    ips                = each.value.destination
    port_matching_type = each.value.port == null ? "ANY" : "SPECIFIC"
    port               = each.value.port
  }
}

resource "unifi_firewall_policy" "iot_block" {
  provider              = unifi
  for_each              = local.iot_pairs
  name                  = "IoT: block other traffic ${replace(each.key, "-", " ")}"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = each.value.source
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = each.value.destination
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "iot" {
  provider            = unifi-legacy
  for_each            = local.iot_pairs
  site                = var.unifi_site
  source_zone_id      = each.value.source
  destination_zone_id = each.value.destination
  before_predefined_ids = concat(
    [for name, policy in unifi_firewall_policy.iot_allow : policy.id if nonsensitive(local.iot_allows[name].pair) == each.key],
    [unifi_firewall_policy.iot_block[each.key].id],
  )

  lifecycle {
    prevent_destroy = true
  }
}
