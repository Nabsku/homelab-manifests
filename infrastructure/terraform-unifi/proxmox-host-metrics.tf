# Prometheus runs on a worker and reaches the hosts with its worker address
# after Cilium masquerading.
resource "unifi_firewall_policy" "talos_allow_proxmox_node_exporter" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    ips                = ["192.168.4.21/32", "192.168.4.22/32", "192.168.4.23/32"]
    matching_target    = "IP"
    port               = "9100"
    port_matching_type = "SPECIFIC"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow Proxmox node-exporter"
  protocol   = "tcp"
  site       = "default"
  source = {
    ips                = ["10.10.10.21/32", "10.10.10.22/32", "10.10.10.23/32"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_proxmox_node_exporter_replies" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "CUSTOM"
  connection_states     = ["ESTABLISHED", "RELATED"]
  create_allow_respond  = false
  destination = {
    ips                = ["10.10.10.21/32", "10.10.10.22/32", "10.10.10.23/32"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow Proxmox node-exporter replies"
  protocol   = "tcp"
  site       = "default"
  source = {
    ips                = ["192.168.4.21/32", "192.168.4.22/32", "192.168.4.23/32"]
    matching_target    = "IP"
    port               = "9100"
    port_matching_type = "SPECIFIC"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# New policies are appended after the Talos -> Internal block. Keep the
# existing admin replies and explicit allows ahead of it.
resource "unifi_firewall_zone_policy_order" "talos_internal_egress" {
  provider            = unifi-legacy
  source_zone_id      = unifi_firewall_zone.talos.id
  destination_zone_id = "dae13c6d-9411-429e-ae2a-e756126359c5"
  before_predefined_ids = [
    unifi_firewall_policy.talos_allow_admin_tcp_responses.id,
    unifi_firewall_policy.talos_allow_admin_icmp_responses.id,
    unifi_firewall_policy.talos_allow_proxmox_node_exporter.id,
    unifi_firewall_policy.burrito_api["proxmox"].id,
    unifi_firewall_policy.talos_block_internal_access.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}
