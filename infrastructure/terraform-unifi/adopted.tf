# Existing custom UniFi objects adopted without changing controller configuration.

resource "unifi_client" "item_192_168_188_112" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "192.168.188.112"
  mac                    = "d8:3a:dd:b9:50:db"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "item_192_168_188_150" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "192.168.188.150"
  mac                    = "00:e0:4c:22:cd:37"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "item_192_168_188_89" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "192.168.188.89"
  mac                    = "dc:a6:32:bd:2e:22"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "pve2" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "192.168.4.22"
  local_dns_record       = "pve2"
  mac                    = "58:47:ca:73:37:49"
  name                   = "pve2"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "talos_cp1" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "10.10.10.17"
  local_dns_record       = "talos-cp1"
  mac                    = "02:11:00:01:01:01"
  name                   = "talos-cp1"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "talos_cp2" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "10.10.10.33"
  local_dns_record       = "talos-cp2"
  mac                    = "02:11:00:02:01:01"
  name                   = "talos-cp2"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "talos_cp3" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "10.10.10.49"
  local_dns_record       = "talos-cp3"
  mac                    = "02:11:00:03:01:01"
  name                   = "talos-cp3"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "talos_w1" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "10.10.10.18"
  local_dns_record       = "talos-w1"
  mac                    = "02:11:00:01:01:02"
  name                   = "talos-w1"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "talos_w2" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "10.10.10.34"
  local_dns_record       = "talos-w2"
  mac                    = "02:11:00:02:01:02"
  name                   = "talos-w2"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "talos_w3" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "10.10.10.50"
  local_dns_record       = "talos-w3"
  mac                    = "02:11:00:03:01:02"
  name                   = "talos-w3"
  site                   = "default"
  skip_forget_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client_qos_rate" "overkill" {
  provider = unifi
  name     = "Overkill"
  qos_rate = {
    max_down = 100000
  }
  site = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_device" "dream_router" {
  provider          = unifi
  bandsteering_mode = "prefer_5g"
  config_network = {
    bonding_enabled = false
    type            = "dhcp"
  }
  disabled           = false
  flowctrl_enabled   = false
  jumboframe_enabled = false
  lcm = {
    brightness_override   = false
    idle_timeout_override = false
  }
  locked                = false
  mac                   = "9c:05:d6:3a:ca:13"
  name                  = "Dream Router"
  outdoor_mode_override = "off"
  outlet_enabled        = false
  radio_table = [
    {
      antenna_gain             = 3
      antenna_id               = -1
      channel                  = "11"
      dfs                      = false
      hard_noise_floor_enabled = false
      ht                       = 20
      loadbalance_enabled      = false
      min_rssi                 = -90
      min_rssi_enabled         = false
      name                     = "ra0"
      radio                    = "ng"
      sens_level_enabled       = false
      tx_power                 = "20"
      tx_power_mode            = "auto"
      vwire_enabled            = true
    },
    {
      antenna_gain             = 4
      antenna_id               = -1
      channel                  = "48"
      dfs                      = false
      hard_noise_floor_enabled = false
      ht                       = 40
      loadbalance_enabled      = false
      min_rssi                 = -90
      min_rssi_enabled         = false
      name                     = "rai0"
      radio                    = "na"
      sens_level_enabled       = false
      tx_power                 = "20"
      tx_power_mode            = "auto"
      vwire_enabled            = true
    },
  ]
  site                = "default"
  switch_vlan_enabled = false

  lifecycle {
    ignore_changes  = [radio_table[0].channel]
    prevent_destroy = true
  }
}

resource "unifi_device" "usw_flex_2_5g_5" {
  provider = unifi
  config_network = {
    bonding_enabled = false
    type            = "dhcp"
  }
  disabled           = false
  flowctrl_enabled   = true
  jumboframe_enabled = true
  lcm = {
    brightness_override   = false
    idle_timeout_override = false
  }
  led = {
    brightness = 100
    color      = "#0000ff"
    override   = "off"
  }
  locked          = false
  mac             = "84:78:48:68:af:cc"
  mgmt_network_id = "c3116b8e-eb5a-406f-94b6-fa04e69f98b1"
  name            = "USW Flex 2.5G 5"
  outlet_enabled  = false
  site            = "default"
  stp = {
    priority = 32768
    version  = "rstp"
  }
  switch_vlan_enabled = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dns_record" "gitlab_wahner_dev" {
  provider    = unifi
  enabled     = true
  name        = "gitlab.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "192.168.188.89"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dns_record" "homer_wahner_dev" {
  provider    = unifi
  enabled     = true
  name        = "homer.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "192.168.188.89"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dns_record" "pi_hole_wahner_dev" {
  provider    = unifi
  enabled     = true
  name        = "pi-hole.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "192.168.188.89"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dns_record" "pve2" {
  provider    = unifi
  enabled     = true
  name        = "pve2.homeops.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "192.168.4.22"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dns_record" "vault_wahner_dev" {
  provider    = unifi
  enabled     = true
  name        = "vault.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "192.168.188.89"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dynamic_dns" "uniwg" {
  provider  = unifi
  host_name = "uniwg"
  interface = "wan"
  server    = null
  service   = "duckdns"
  site      = "default"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [login, password]
  }
}

resource "unifi_firewall_group" "talos_admin_tcp" {
  provider = unifi
  members  = ["22", "80", "443", "50000", "6443", "8132"]
  name     = "Talos Admin and Ingress TCP"
  site     = "default"
  type     = "port-group"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_admin_icmp" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = true
  destination = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow admin ICMP"
  protocol   = "icmp"
  site       = "default"
  source = {
    ips                = ["192.168.188.0/24"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_admin_icmp_responses" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "CUSTOM"
  connection_states     = ["RELATED", "ESTABLISHED"]
  create_allow_respond  = false
  destination = {
    ips                = ["192.168.188.0/24"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow admin ICMP responses"
  protocol   = "icmp"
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

resource "unifi_firewall_policy" "talos_allow_admin_tcp" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = true
  destination = {
    ips = [
      "10.10.10.10/32",
      "10.10.10.11/32",
      "10.10.10.12/32",
      "10.10.10.13/32",
      "10.10.10.21/32",
      "10.10.10.22/32",
      "10.10.10.23/32",
      "10.10.10.129/32",
      # Disposable QuePaxa benchmark VMs (infrastructure/terraform/bench.tf).
      "10.10.10.201/32",
      "10.10.10.202/32",
      "10.10.10.203/32",
    ]
    matching_target    = "IP"
    port_group_id      = unifi_firewall_group.talos_admin_tcp.id
    port_matching_type = "OBJECT"
    zone_id            = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow admin and ingress TCP"
  protocol   = "tcp"
  site       = "default"
  source = {
    ips                = ["192.168.188.0/24"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_admin_tcp_responses" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "CUSTOM"
  connection_states     = ["RELATED", "ESTABLISHED"]
  create_allow_respond  = false
  destination = {
    ips                = ["192.168.188.0/24"]
    matching_target    = "IP"
    port_matching_type = "ANY"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow admin TCP responses"
  protocol   = "tcp"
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

resource "unifi_firewall_policy" "talos_allow_dhcp_to_gateway" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    matching_target    = "ANY"
    port               = "67"
    port_matching_type = "SPECIFIC"
    zone_id            = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow DHCP to gateway"
  protocol   = "udp"
  site       = "default"
  source = {
    matching_target    = "ANY"
    port               = "68"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.talos.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_icmp_to_gateway" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow ICMP to gateway"
  protocol   = "icmp"
  site       = "default"
  source = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  depends_on = [unifi_firewall_policy.talos_allow_dhcp_to_gateway]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_dns_to_gateway" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    ips                = ["10.10.10.1/32"]
    matching_target    = "IP"
    port               = "53"
    port_matching_type = "SPECIFIC"
    zone_id            = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  }
  enabled    = true
  ip_version = "IPV4"
  logging    = false
  name       = "Talos: allow DNS to gateway"
  protocol   = "tcp_udp"
  site       = "default"
  source = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  depends_on = [unifi_firewall_policy.talos_allow_icmp_to_gateway]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_allow_same_zone_traffic" {
  provider              = unifi
  action                = "ALLOW"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "BOTH"
  logging    = false
  name       = "Talos: allow same-zone traffic"
  protocol   = "all"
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

resource "unifi_firewall_policy" "talos_block_internal_access" {
  provider              = unifi
  action                = "BLOCK"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }
  enabled    = true
  ip_version = "BOTH"
  logging    = false
  name       = "Talos: block Internal access"
  protocol   = "all"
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

resource "unifi_firewall_policy" "talos_block_other_gateway_access" {
  provider              = unifi
  action                = "BLOCK"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = "dfe7b79d-bf5d-427b-b9b9-1e535fd9ffd8"
  }
  enabled    = true
  ip_version = "BOTH"
  logging    = false
  name       = "Talos: block other gateway access"
  protocol   = "all"
  site       = "default"
  source = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  depends_on = [unifi_firewall_policy.talos_allow_dns_to_gateway]

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "talos_block_other_internal_ingress" {
  provider              = unifi
  action                = "BLOCK"
  connection_state_type = "ALL"
  connection_states     = []
  create_allow_respond  = false
  destination = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = unifi_firewall_zone.talos.id
  }
  enabled    = true
  ip_version = "BOTH"
  logging    = false
  name       = "Talos: block other Internal ingress"
  protocol   = "all"
  site       = "default"
  source = {
    matching_target    = "ANY"
    port_matching_type = "ANY"
    zone_id            = "dae13c6d-9411-429e-ae2a-e756126359c5"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "talos" {
  provider    = unifi
  name        = "Talos"
  network_ids = [unifi_network.talos_vms.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "talos" {
  provider      = unifi
  auto_scale    = false
  dhcp_guarding = null
  dhcp_relay    = null
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
      servers = null
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "192.168.4.10"
    stop                = "192.168.4.254"
    tftp_server         = null
    time_offset_enabled = false
    unifi_controller    = null
    wins = {
      addresses = null
      enabled   = false
    }
    wpad_url = null
  }
  dhcp_v6_server  = null
  domain_name     = "homeops.wahner.dev"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ip_aliases      = null
  ipv6 = {
    aliases                   = null
    client_address_assignment = "slaac"
    interface_type            = "none"
    pd = {
      auto_prefixid_enabled = true
      interface             = null
      prefixid              = null
      start                 = "::2"
      stop                  = "::7d1"
    }
    ra = {
      enabled            = true
      preferred_lifetime = "4h0m0s"
      priority           = "high"
    }
    static_subnet = null
  }
  lte_lan                   = true
  multicast_dns             = true
  name                      = "talos"
  nat_outbound_ip_addresses = null
  network_isolation         = false
  purpose                   = "corporate"
  setting_preference        = "manual"
  site                      = "default"
  subnet                    = "192.168.4.1/24"
  third_party_gateway       = false
  vlan                      = 2

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "talos_vms" {
  provider      = unifi
  auto_scale    = false
  dhcp_guarding = null
  dhcp_relay    = null
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
      servers = null
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    # The six static Talos nodes occupy .11-.13 and .21-.23; keep DHCP
    # above them without growing the existing pool's upper boundary.
    start               = "10.10.10.24"
    stop                = "10.10.10.63"
    tftp_server         = null
    time_offset_enabled = false
    unifi_controller    = null
    wins = {
      addresses = null
      enabled   = false
    }
    wpad_url = null
  }
  dhcp_v6_server  = null
  domain_name     = "wahner.dev"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ip_aliases      = null
  ipv6 = {
    aliases                   = null
    interface_type            = "none"
    client_address_assignment = "slaac"
    pd = {
      auto_prefixid_enabled = false
      interface             = "wan"
      prefixid              = "0"
      start                 = "::2"
      stop                  = "::7d1"
    }
    ra = {
      enabled = false
    }
    static_subnet = null
  }
  lte_lan                   = false
  multicast_dns             = false
  name                      = "Talos VMs"
  nat_outbound_ip_addresses = null
  network_isolation         = false
  purpose                   = "corporate"
  setting_preference        = "manual"
  site                      = "default"
  subnet                    = "10.10.10.1/24"
  third_party_gateway       = false
  vlan                      = 110

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_port_profile" "proxmox_talos_trunk" {
  provider                       = unifi-legacy
  autoneg                        = true
  dot1x_ctrl                     = null
  dot1x_idle_timeout             = 0
  egress_rate_limit_kbps_enabled = false
  excluded_network_ids           = []
  forward                        = "customize"
  full_duplex                    = false
  isolation                      = false
  lldpmed_enabled                = false
  lldpmed_notify_enabled         = false
  name                           = "Proxmox Talos Trunk"
  native_networkconf_id          = unifi_network.talos.id
  op_mode                        = null
  poe_mode                       = null
  port_security_enabled          = false
  port_security_mac_address      = []
  priority_queue1_level          = 0
  priority_queue2_level          = 0
  priority_queue3_level          = 0
  priority_queue4_level          = 0
  site                           = "default"
  stormctrl_bcast_enabled        = false
  stormctrl_mcast_enabled        = false
  stormctrl_type                 = null
  stormctrl_ucast_enabled        = false
  stp_port_mode                  = false
  tagged_vlan_mgmt               = null
  voice_networkconf_id           = null

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [dot1x_ctrl, op_mode]
  }
}

resource "unifi_vpn_server" "wireguard" {
  provider = unifi
  dns = {
    enabled = false
    servers = null
  }
  enabled          = true
  l2tp             = null
  name             = "WireGuard"
  openvpn          = null
  radiusprofile_id = "aec4f47d-8ac9-41ac-9bb0-3ac4bb3f2daa"
  site             = "default"
  subnet           = "192.168.2.1/24"
  wan = {
    interface = "wan"
    ip        = "any"
  }
  wireguard = {
    port = 51820
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [wireguard.private_key]
  }
}

resource "unifi_wan" "internet_1" {
  provider = unifi
  dhcpv6 = {
    cos     = 0
    options = null
    pd = {
      size      = 64
      size_auto = true
    }
    wan_delegation_type = "pd"
  }
  dns = {
    ipv6 = {
      preference = "auto"
      primary    = null
      secondary  = null
    }
    preference = "manual"
    primary    = "9.9.9.9"
    secondary  = "1.1.1.1"
  }
  dslite = {
    remote_host_auto = true
  }
  enabled = true
  igmp_proxy = {
    downstream = "none"
    upstream   = false
  }
  ip_aliases              = null
  ipv6_setting_preference = "manual"
  load_balance = {
    failover_priority = 1
    type              = "weighted"
    weight            = 99
  }
  mac_override_enabled = false
  name                 = "Internet 1"
  networkgroup         = "WAN"
  provider_capabilities = {
    download_kilobits_per_second = 306000
    upload_kilobits_per_second   = 149000
  }
  report_wan_event   = false
  setting_preference = "manual"
  site               = "default"
  type               = "pppoe"
  type_v6            = "dhcpv6"
  vlan = {
    enabled = true
    id      = 7
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [username]
  }
}

resource "unifi_wireguard_peer" "iphone" {
  provider     = unifi
  allowed_ips  = []
  interface_ip = "192.168.2.2"
  name         = "iPhone"
  network_id   = unifi_vpn_server.wireguard.id
  public_key   = "hurhuY8+n7hcDChq553Mx1mtCjVimMN4Mvq3/ypckDI="
  site         = "default"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [preshared_key]
  }
}

resource "unifi_wireguard_peer" "macbook" {
  provider     = unifi
  allowed_ips  = []
  interface_ip = "192.168.2.3"
  name         = "MacBook"
  network_id   = unifi_vpn_server.wireguard.id
  public_key   = "Nz0XPZDmV8WbiVL7l7k6624EfEG21kZ+OQciFzbMBGI="
  site         = "default"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [preshared_key]
  }
}

resource "unifi_wlan" "boulderbuero" {
  provider = unifi
  ap_group = {
    ids  = ["db379ed8-5f50-48d3-9d5e-fc149bccb14a"]
    mode = "all"
  }
  bss_transition       = true
  dtim_6e              = 3
  dtim_mode            = "default"
  dtim_na              = 3
  dtim_ng              = 1
  enabled              = true
  enhanced_iot         = false
  fast_roaming_enabled = false
  group_rekey          = 0
  hide_ssid            = false
  hotspot2conf_enabled = false
  iapp_enabled         = true
  is_guest             = false
  l2_isolation         = false
  mac_filter = {
    enabled = false
    list    = null
    policy  = "allow"
  }
  minimum_data_rate_2g_kbps      = 1000
  minimum_data_rate_5g_kbps      = 6000
  minrate_setting_preference     = "auto"
  mlo_enabled                    = false
  multicast_enhance              = true
  name                           = "Boulderbuero"
  nas_identifier_type            = "bssid"
  network_id                     = "c3116b8e-eb5a-406f-94b6-fa04e69f98b1"
  no2ghz_oui                     = true
  pmf_mode                       = "disabled"
  private_preshared_keys         = null
  private_preshared_keys_enabled = false
  proxy_arp                      = true
  radius = {
    mac_auth_enabled = false
  }
  security      = "wpapsk"
  site          = "default"
  uapsd         = true
  user_group_id = "57523140-5eb7-4553-9c0f-a00f8baee654"
  vlan          = null
  vlan_enabled  = false
  wlan_band     = "both"
  wlan_bands    = ["2g", "5g"]
  wpa = {
    enc  = "ccmp"
    mode = "wpa2"
  }
  wpa3 = {
    enhanced_192 = false
    fast_roaming = false
    support      = false
    transition   = false
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [passphrase]
  }
}
