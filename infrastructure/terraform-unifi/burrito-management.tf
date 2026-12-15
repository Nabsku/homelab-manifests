# Cilium restricts pods before masquerading. UniFi sees the worker addresses.
locals {
  burrito_workers = ["10.10.10.21/32", "10.10.10.22/32", "10.10.10.23/32"]
  burrito_proxmox = ["192.168.4.21/32", "192.168.4.22/32", "192.168.4.23/32"]
}

resource "unifi_firewall_policy" "burrito_api" {
  for_each = {
    unifi   = { name = "UniFi", ips = ["192.168.4.1/32"], port = "443", zone = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8" }
    proxmox = { name = "Proxmox", ips = local.burrito_proxmox, port = "8006", zone = "dae13c6d-9411-429e-ae2a-e756126359c5" }
  }

  provider              = unifi
  name                  = "Talos: allow Burrito to ${each.value.name} API"
  site                  = "default"
  enabled               = true
  action                = "ALLOW"
  ip_version            = "IPV4"
  protocol              = "tcp"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  logging               = false
  source = {
    ips                = local.burrito_workers
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  destination = {
    ips                = each.value.ips
    matching_target    = "IP"
    port               = each.value.port
    port_matching_type = "SPECIFIC"
    zone_id            = each.value.zone
  }
}

# Internal -> Talos has a catch-all block ahead of the predefined return rules.
resource "unifi_firewall_policy" "burrito_proxmox_replies" {
  provider              = unifi
  name                  = "Talos: allow Proxmox API replies to Burrito"
  site                  = "default"
  enabled               = true
  action                = "ALLOW"
  ip_version            = "IPV4"
  protocol              = "tcp"
  connection_state_type = "CUSTOM"
  connection_states     = ["ESTABLISHED", "RELATED"]
  create_allow_respond  = false
  logging               = false
  source = {
    ips                = local.burrito_proxmox
    matching_target    = "IP"
    port               = "8006"
    port_matching_type = "SPECIFIC"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }
  destination = {
    ips                = local.burrito_workers
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
}
