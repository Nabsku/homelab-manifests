# WireGuard clients use the controller's dedicated Vpn firewall zone. Keep the
# ingress exception narrow: only the fixed Envoy VIP and HTTP(S) ports.
resource "unifi_firewall_group" "talos_ingress_tcp" {
  provider = unifi
  members  = ["80", "443"]
  name     = "Talos Ingress TCP"
  site     = "default"
  type     = "port-group"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_group" "talos_wireguard_clients" {
  provider = unifi
  members  = ["192.168.2.0/24"]
  name     = "Talos WireGuard Clients"
  site     = "default"
  type     = "address-group"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy" "wireguard_ingress" {
  provider                  = unifi-legacy
  action                    = "ALLOW"
  auto_allow_return_traffic = true
  connection_state_type     = "ALL"
  destination = {
    port_group_id = unifi_firewall_group.talos_ingress_tcp.id
    ips           = ["10.10.10.129"]
    zone_id       = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow WireGuard ingress TCP"
  protocol   = "tcp"
  site       = "default"
  source = {
    ip_group_id = unifi_firewall_group.talos_wireguard_clients.id
    zone_id     = "147f7ed3-e816-4e02-b95f-3f4323b5a553"
  }

  depends_on = [
    unifi_firewall_zone_policy_order.talos_internal_ingress,
  ]

  lifecycle {
    prevent_destroy = true
  }
}

# The community provider exposes the existing adopted policies but cannot set
# their controller-assigned index. Keep this existing order resource on the
# Internal -> Talos pair so its prevent_destroy boundary is preserved.
resource "unifi_firewall_zone_policy_order" "talos_internal_ingress" {
  provider            = unifi-legacy
  source_zone_id      = "dae13c6d-9411-429e-ae2a-e756126359c5"
  destination_zone_id = unifi_firewall_zone.talos.id
  before_predefined_ids = [
    unifi_firewall_policy.talos_allow_admin_tcp.id,
    unifi_firewall_policy.talos_allow_admin_icmp.id,
    unifi_firewall_policy.talos_allow_proxmox_node_exporter_replies.id,
    unifi_firewall_policy.burrito_proxmox_replies.id,
    unifi_firewall_policy.talos_block_other_internal_ingress.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}

# WireGuard traffic is classified in UniFi's dedicated Vpn zone. Keep the
# allow policy ahead of the predefined Vpn -> Talos block.
resource "unifi_firewall_zone_policy_order" "talos_vpn_ingress" {
  provider            = unifi-legacy
  source_zone_id      = "147f7ed3-e816-4e02-b95f-3f4323b5a553"
  destination_zone_id = unifi_firewall_zone.talos.id
  before_predefined_ids = [
    unifi_firewall_zone_policy.admin_wireguard_talos.id,
    unifi_firewall_zone_policy.wireguard_ingress.id,
  ]

  lifecycle {
    prevent_destroy = true
  }
}
