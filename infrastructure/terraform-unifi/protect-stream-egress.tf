# Protect Pods use their worker node's source address after Cilium masquerading.
resource "unifi_firewall_policy" "talos_allow_protect_rtsps" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    ips                = ["192.168.4.1/32"]
    matching_target    = "IP"
    port               = "7441"
    port_matching_type = "SPECIFIC"
    zone_id            = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow Protect RTSPS"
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
