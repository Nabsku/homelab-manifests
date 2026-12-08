resource "unifi_network" "tailscale_api_router" {
  provider           = unifi
  name               = "Tailscale API Router"
  site               = var.unifi_site
  purpose            = "corporate"
  setting_preference = "manual"
  subnet             = "10.10.13.1/29"
  vlan               = 113
  # Assign the zone and verify policy order before enabling the segment.
  enabled             = true
  auto_scale          = false
  gateway_type        = "default"
  third_party_gateway = false
  internet_access     = true
  network_isolation   = false
  multicast_dns       = false
  igmp_snooping       = false
  lte_lan             = false

  dhcp_server = {
    enabled = false
  }
  dhcp_v6_server = {
    enabled = false
  }
  ipv6 = {
    interface_type = "none"
    ra = {
      enabled = false
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "tailscale_api_router" {
  provider    = unifi
  name        = unifi_network.tailscale_api_router.name
  site        = var.unifi_site
  network_ids = [unifi_network.tailscale_api_router.id]

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  tailscale_api_router_ip = "10.10.13.2/32"
  tailscale_api_router_peers = merge(
    { for name, zone in data.unifi_firewall_zone.capi_lab_peer : name => zone.id },
    { Talos = unifi_firewall_zone.talos.id, "CAPI Lab" = unifi_firewall_zone.capi_lab.id },
  )

  tailscale_api_router_pairs = merge(
    { for name, id in local.tailscale_api_router_peers : "to-${name}" => {
      source = unifi_firewall_zone.tailscale_api_router.id, destination = id
    } },
    { for name, id in local.tailscale_api_router_peers : "from-${name}" => {
      source = id, destination = unifi_firewall_zone.tailscale_api_router.id
    } },
  )

  # Each directed pair allows at most one exception before blocking both families.
  tailscale_api_router_allows = {
    "to-Talos"      = { name = "allow Kubernetes API", source = local.tailscale_api_router_ip, destination = "10.10.10.10/32", port = "6443", protocol = "tcp", reply = false }
    "from-Talos"    = { name = "allow Talos replies", source = null, destination = local.tailscale_api_router_ip, port = null, protocol = "all", reply = true }
    "to-Gateway"    = { name = "allow gateway DNS", source = local.tailscale_api_router_ip, destination = "10.10.13.1/32", port = "53", protocol = "tcp_udp", reply = false }
    "from-Gateway"  = { name = "allow gateway replies", source = null, destination = local.tailscale_api_router_ip, port = null, protocol = "all", reply = true }
    "to-External"   = { name = "allow Internet egress", source = local.tailscale_api_router_ip, destination = null, port = null, protocol = "all", reply = false }
    "from-External" = { name = "allow Internet replies", source = null, destination = local.tailscale_api_router_ip, port = null, protocol = "all", reply = true }
    "from-Internal" = { name = "allow SSH from pve3", source = "192.168.4.23/32", destination = local.tailscale_api_router_ip, port = "22", protocol = "tcp", reply = false }
    "to-Internal"   = { name = "allow pve3 SSH replies", source = local.tailscale_api_router_ip, destination = "192.168.4.23/32", port = null, protocol = "tcp", reply = true }
  }
}

resource "unifi_firewall_policy" "tailscale_api_router_allow" {
  provider              = unifi
  for_each              = local.tailscale_api_router_allows
  name                  = "Tailscale API Router: ${each.value.name}"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = each.value.protocol
  connection_state_type = each.value.reply ? "CUSTOM" : "ALL"
  connection_states     = each.value.reply ? ["ESTABLISHED", "RELATED"] : []
  create_allow_respond  = false
  source = {
    zone_id            = local.tailscale_api_router_pairs[each.key].source
    matching_target    = each.value.source == null ? "ANY" : "IP"
    ips                = each.value.source == null ? null : [each.value.source]
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = local.tailscale_api_router_pairs[each.key].destination
    matching_target    = each.value.destination == null ? "ANY" : "IP"
    ips                = each.value.destination == null ? null : [each.value.destination]
    port_matching_type = each.value.port == null ? "ANY" : "SPECIFIC"
    port               = each.value.port
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "tailscale_api_router_block" {
  provider              = unifi
  for_each              = local.tailscale_api_router_pairs
  name                  = "Tailscale API Router: block other traffic ${replace(each.key, "-", " ")}"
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

resource "unifi_firewall_zone_policy_order" "tailscale_api_router" {
  provider            = unifi-legacy
  for_each            = local.tailscale_api_router_pairs
  site                = var.unifi_site
  source_zone_id      = each.value.source
  destination_zone_id = each.value.destination
  before_predefined_ids = concat(
    contains(keys(local.tailscale_api_router_allows), each.key) ? [unifi_firewall_policy.tailscale_api_router_allow[each.key].id] : [],
    [unifi_firewall_policy.tailscale_api_router_block[each.key].id],
  )

  lifecycle {
    prevent_destroy = true
  }
}
