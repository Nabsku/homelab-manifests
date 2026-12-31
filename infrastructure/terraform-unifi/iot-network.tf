variable "iot_network_enabled" {
  description = "Provision the isolated IoT network and its zone policies."
  type        = bool
  default     = false
  nullable    = false
}

variable "iot_hue_client_ips" {
  description = "Fixed IPv4 addresses of Home Assistant and selected phones in Internal. An empty set leaves local Hue access closed."
  type        = set(string)
  default     = []
  nullable    = false
  sensitive   = true

  validation {
    condition     = alltrue([for ip in var.iot_hue_client_ips : can(cidrnetmask("${ip}/32"))])
    error_message = "Use only single IPv4 addresses without prefix lengths."
  }
}

locals {
  iot_subnet     = "10.10.20.0/24"
  iot_gateway_ip = cidrhost(local.iot_subnet, 1)
  iot_hue_cidr   = "${cidrhost(local.iot_subnet, 10)}/32"
}

resource "unifi_network" "iot" {
  provider            = unifi
  count               = var.iot_network_enabled ? 1 : 0
  name                = "IoT"
  site                = var.unifi_site
  purpose             = "corporate"
  setting_preference  = "manual"
  subnet              = "${local.iot_gateway_ip}/${split("/", local.iot_subnet)[1]}"
  vlan                = 120
  enabled             = true
  auto_scale          = false
  gateway_type        = "default"
  third_party_gateway = false
  internet_access     = true
  network_isolation   = false # The zone policies own routing exceptions and isolation.
  multicast_dns       = false
  igmp_snooping       = false
  lte_lan             = false

  dhcp_server = {
    enabled           = true
    conflict_checking = true
    # Keep fixed addresses, including the bridge address, outside the dynamic pool.
    start = cidrhost(local.iot_subnet, 20)
    stop  = cidrhost(local.iot_subnet, -2)
    dns = {
      enabled = true
      servers = [local.iot_gateway_ip]
    }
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

# Only the zone owns network membership.
resource "unifi_firewall_zone" "iot" {
  provider    = unifi
  count       = var.iot_network_enabled ? 1 : 0
  name        = unifi_network.iot[count.index].name
  site        = var.unifi_site
  network_ids = [unifi_network.iot[count.index].id]

  lifecycle {
    prevent_destroy = true
  }
}
