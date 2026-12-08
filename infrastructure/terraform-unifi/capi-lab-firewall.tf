# Use provider-native IDs, not the Integration API's separate UUID namespace.
# Historical dual-stack plans resolved these names; recheck for this draft.
data "unifi_firewall_zone" "capi_lab_peer" {
  provider = unifi
  for_each = toset(["Internal", "External", "Gateway", "Vpn", "Dmz", "Hotspot"])
  name     = each.key
  site     = var.unifi_site
}

locals {
  capi_lab_private_zones = {
    Talos    = unifi_firewall_zone.talos.id
    Internal = data.unifi_firewall_zone.capi_lab_peer["Internal"].id
    Vpn      = data.unifi_firewall_zone.capi_lab_peer["Vpn"].id
    Dmz      = data.unifi_firewall_zone.capi_lab_peer["Dmz"].id
    Hotspot  = data.unifi_firewall_zone.capi_lab_peer["Hotspot"].id
  }
}

# Management API access for the VM107 CAPI control plane.
resource "unifi_firewall_policy" "capi_lab_vm107_api" {
  provider              = unifi
  name                  = "CAPI Lab: allow VM107 API"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "tcp"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Internal"].id
    matching_target    = "IP"
    ips                = ["192.168.188.0/22"]
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "IP"
    ips                = ["10.10.11.107/32"]
    port_matching_type = "SPECIFIC"
    port               = "6443"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_vm107_api_replies" {
  provider              = unifi
  name                  = "CAPI Lab: allow VM107 API replies"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "tcp"
  connection_state_type = "CUSTOM"
  connection_states     = ["ESTABLISHED", "RELATED"]
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "IP"
    ips                = ["10.10.11.107/32"]
    port_matching_type = "SPECIFIC"
    port               = "6443"
  }
  destination = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Internal"].id
    matching_target    = "IP"
    ips                = ["192.168.188.0/22"]
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Self-managed CAPMOX can run on either existing, schedulable lab node.
resource "unifi_firewall_policy" "capi_lab_proxmox_api" {
  provider              = unifi
  name                  = "CAPI Lab: allow pve3 API"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "tcp"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "IP"
    ips                = ["10.10.11.107/32", "10.10.11.108/32"]
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Internal"].id
    matching_target    = "IP"
    ips                = ["192.168.4.23/32"]
    port_matching_type = "SPECIFIC"
    port               = "8006"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_proxmox_api_replies" {
  provider              = unifi
  name                  = "CAPI Lab: allow pve3 API replies"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "tcp"
  connection_state_type = "CUSTOM"
  connection_states     = ["ESTABLISHED", "RELATED"]
  create_allow_respond  = false
  source = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Internal"].id
    matching_target    = "IP"
    ips                = ["192.168.4.23/32"]
    port_matching_type = "SPECIFIC"
    port               = "8006"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "IP"
    ips                = ["10.10.11.107/32", "10.10.11.108/32"]
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Whole-zone blocks include production global IPv6, not just RFC1918/ULA.
resource "unifi_firewall_policy" "capi_lab_block_private_egress" {
  provider              = unifi
  for_each              = local.capi_lab_private_zones
  name                  = "CAPI Lab: block access to ${each.key}"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = each.value
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_block_private_ingress" {
  provider              = unifi
  for_each              = local.capi_lab_private_zones
  name                  = "CAPI Lab: block ingress from ${each.key}"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = each.value
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_gateway_dns" {
  provider              = unifi
  name                  = "CAPI Lab: allow gateway DNS"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "tcp_udp"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Gateway"].id
    matching_target    = "IP"
    ips                = ["10.10.11.1/32"]
    port_matching_type = "SPECIFIC"
    port               = "53"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_block_gateway_egress" {
  provider              = unifi
  name                  = "CAPI Lab: block other gateway access"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Gateway"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_gateway_replies" {
  provider              = unifi
  name                  = "CAPI Lab: allow gateway replies"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "all"
  connection_state_type = "CUSTOM"
  connection_states     = ["ESTABLISHED", "RELATED"]
  create_allow_respond  = false
  source = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Gateway"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_block_gateway_ingress" {
  provider              = unifi
  name                  = "CAPI Lab: block other gateway ingress"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["Gateway"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_internet_egress" {
  provider              = unifi
  name                  = "CAPI Lab: allow Internet egress"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["External"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Prevent IPv6 from falling through to the predefined Internet allow.
resource "unifi_firewall_policy" "capi_lab_block_internet_egress" {
  provider              = unifi
  name                  = "CAPI Lab: block other Internet egress"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["External"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# RELATED covers conntrack-recognized IPv4 ICMP errors.
resource "unifi_firewall_policy" "capi_lab_internet_replies" {
  provider              = unifi
  name                  = "CAPI Lab: allow Internet replies"
  site                  = var.unifi_site
  action                = "ALLOW"
  enabled               = true
  ip_version            = "IPV4"
  protocol              = "all"
  connection_state_type = "CUSTOM"
  connection_states     = ["ESTABLISHED", "RELATED"]
  create_allow_respond  = false
  source = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["External"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "capi_lab_block_internet_ingress" {
  provider              = unifi
  name                  = "CAPI Lab: block unsolicited Internet ingress"
  site                  = var.unifi_site
  action                = "BLOCK"
  enabled               = true
  ip_version            = "BOTH"
  protocol              = "all"
  connection_state_type = "ALL"
  create_allow_respond  = false
  source = {
    zone_id            = data.unifi_firewall_zone.capi_lab_peer["External"].id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }
  destination = {
    zone_id            = unifi_firewall_zone.capi_lab.id
    matching_target    = "ANY"
    port_matching_type = "ANY"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Policy creation order is not evaluation order. Place every new pair's custom
# policies before predefined allows; no existing non-lab pair is changed.
resource "unifi_firewall_zone_policy_order" "capi_lab_private_egress" {
  provider            = unifi-legacy
  for_each            = local.capi_lab_private_zones
  site                = var.unifi_site
  source_zone_id      = unifi_firewall_zone.capi_lab.id
  destination_zone_id = each.value
  before_predefined_ids = each.key == "Internal" ? [
    unifi_firewall_policy.capi_lab_vm107_api_replies.id,
    unifi_firewall_policy.capi_lab_proxmox_api.id,
    unifi_firewall_policy.capi_lab_block_private_egress[each.key].id,
  ] : [unifi_firewall_policy.capi_lab_block_private_egress[each.key].id]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "capi_lab_private_ingress" {
  provider            = unifi-legacy
  for_each            = local.capi_lab_private_zones
  site                = var.unifi_site
  source_zone_id      = each.value
  destination_zone_id = unifi_firewall_zone.capi_lab.id
  before_predefined_ids = each.key == "Internal" ? [
    unifi_firewall_policy.capi_lab_vm107_api.id,
    unifi_firewall_policy.capi_lab_proxmox_api_replies.id,
    unifi_firewall_policy.capi_lab_block_private_ingress[each.key].id,
  ] : [unifi_firewall_policy.capi_lab_block_private_ingress[each.key].id]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "capi_lab_gateway_egress" {
  provider            = unifi-legacy
  site                = var.unifi_site
  source_zone_id      = unifi_firewall_zone.capi_lab.id
  destination_zone_id = data.unifi_firewall_zone.capi_lab_peer["Gateway"].id
  before_predefined_ids = [
    unifi_firewall_policy.capi_lab_gateway_dns.id,
    unifi_firewall_policy.capi_lab_block_gateway_egress.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "capi_lab_gateway_ingress" {
  provider            = unifi-legacy
  site                = var.unifi_site
  source_zone_id      = data.unifi_firewall_zone.capi_lab_peer["Gateway"].id
  destination_zone_id = unifi_firewall_zone.capi_lab.id
  before_predefined_ids = [
    unifi_firewall_policy.capi_lab_gateway_replies.id,
    unifi_firewall_policy.capi_lab_block_gateway_ingress.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "capi_lab_internet_egress" {
  provider            = unifi-legacy
  site                = var.unifi_site
  source_zone_id      = unifi_firewall_zone.capi_lab.id
  destination_zone_id = data.unifi_firewall_zone.capi_lab_peer["External"].id
  before_predefined_ids = [
    unifi_firewall_policy.capi_lab_internet_egress.id,
    unifi_firewall_policy.capi_lab_block_internet_egress.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "capi_lab_internet_ingress" {
  provider            = unifi-legacy
  site                = var.unifi_site
  source_zone_id      = data.unifi_firewall_zone.capi_lab_peer["External"].id
  destination_zone_id = unifi_firewall_zone.capi_lab.id
  before_predefined_ids = [
    unifi_firewall_policy.capi_lab_internet_replies.id,
    unifi_firewall_policy.capi_lab_block_internet_ingress.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}
