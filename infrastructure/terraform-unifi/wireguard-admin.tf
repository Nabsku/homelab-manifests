# Break-glass access uses a separate peer identity and tunnel address. The
# private key is held in macOS Keychain; only the public key belongs in Git.
resource "unifi_wireguard_peer" "admin_breakglass" {
  provider     = unifi
  allowed_ips  = []
  interface_ip = "192.168.2.4"
  name         = "Admin break-glass"
  network_id   = unifi_vpn_server.wireguard.id
  public_key   = "TLnUirbm6WQ6+szCFUsW6T0vTaNYSzmvEdrGCxSpSEc="
  site         = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_group" "wireguard_admin_clients" {
  provider = unifi
  # UniFi's address-group API accepts a single host without a /32 suffix.
  # The resulting logical source scope remains exactly 192.168.2.4/32.
  members = ["192.168.2.4"]
  name    = "WireGuard Admin Break-glass"
  site    = "default"
  type    = "address-group"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone_policy" "admin_wireguard_talos" {
  provider                  = unifi-legacy
  action                    = "ALLOW"
  auto_allow_return_traffic = true
  connection_state_type     = "ALL"
  description               = "Break-glass admin peer 192.168.2.4/32 to the Talos zone"
  destination = {
    zone_id = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow break-glass WireGuard admin"
  protocol   = "all"
  site       = "default"
  source = {
    ip_group_id = unifi_firewall_group.wireguard_admin_clients.id
    zone_id     = "147f7ed3-e816-4e02-b95f-3f4323b5a553"
  }

  lifecycle {
    prevent_destroy = true
  }
}
