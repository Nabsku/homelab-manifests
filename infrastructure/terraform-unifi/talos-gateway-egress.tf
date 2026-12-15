# The community provider appends new policies and cannot set their index. Keep
# explicit allows ahead of the Talos -> Gateway catch-all block.
# The pinned provider cannot configure individual ICMPv6 types. Restrict
# control traffic to the gateway's link-local and NDP/RA multicast addresses,
# not global destinations, other VLANs or the Internet.
resource "unifi_firewall_policy" "talos_allow_ipv6_link_local_control" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    ips                = ["fe80::/10", "ff02::1", "ff02::2", "ff02::1:ff00:0/104"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  }
  # Retain the protected object and its order; stop permitting the retired path.
  enabled    = false
  ip_version = "IPV6"
  logging    = false
  name       = "Talos: allow link-local IPv6 control to gateway"
  protocol   = "icmpv6"
  site       = "default"
  source = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy_order" "talos_gateway_egress" {
  provider            = unifi-legacy
  source_zone_id      = unifi_firewall_zone.talos.id
  destination_zone_id = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  before_predefined_ids = [
    unifi_firewall_policy.talos_allow_ipv6_link_local_control.id,
    unifi_firewall_policy.talos_allow_dhcp_to_gateway.id,
    unifi_firewall_policy.talos_allow_icmp_to_gateway.id,
    unifi_firewall_policy.talos_allow_dns_to_gateway.id,
    unifi_firewall_policy.talos_allow_protect_rtsps.id,
    unifi_firewall_policy.burrito_api["unifi"].id,
    unifi_firewall_policy.talos_block_other_gateway_access.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}
