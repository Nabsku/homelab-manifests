# Disabled IPv4-only foundation draft: verify policy order and address allocation
# before separately approving activation. No VM or switch-port ownership here.
resource "unifi_network" "capi_lab" {
  provider            = unifi
  name                = "CAPI Lab"
  site                = var.unifi_site
  purpose             = "corporate"
  setting_preference  = "manual"
  subnet              = "10.10.11.1/24"
  vlan                = 111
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

# This resource alone owns zone membership; do not set network.firewall_zone_id.
resource "unifi_firewall_zone" "capi_lab" {
  provider    = unifi
  name        = "CAPI Lab"
  site        = var.unifi_site
  network_ids = [unifi_network.capi_lab.id]

  lifecycle {
    prevent_destroy = true
  }
}
