mock_provider "unifi" {}
mock_provider "unifi-legacy" {}

variables {
  unifi_state_passphrase = "test-only-passphrase-no-remote-backend"
}

run "iot_is_opt_in" {
  command = plan

  variables {
    iot_hue_client_ips = ["192.0.2.11"]
  }

  assert {
    condition = (
      length(unifi_network.iot) == 0 && length(unifi_firewall_zone.iot) == 0 &&
      length(unifi_firewall_policy.iot_allow) == 0 && length(unifi_firewall_policy.iot_block) == 0 &&
      length(unifi_firewall_zone_policy_order.iot) == 0
    )
    error_message = "The default plan must not provision IoT resources."
  }
}

run "iot_is_routed_with_explicit_isolation" {
  command = plan

  variables {
    iot_network_enabled = true
  }

  assert {
    condition = (
      unifi_network.iot[0].vlan == 120 && unifi_network.iot[0].subnet == "10.10.20.1/24" &&
      unifi_network.iot[0].dhcp_server.enabled && unifi_network.iot[0].dhcp_server.start == "10.10.20.20" &&
      unifi_network.iot[0].dhcp_server.dns.servers[0] == "10.10.20.1" &&
      !unifi_network.iot[0].multicast_dns && !unifi_network.iot[0].dhcp_v6_server.enabled &&
      unifi_network.iot[0].ipv6.interface_type == "none" && !unifi_network.iot[0].ipv6.ra.enabled
    )
    error_message = "IoT needs IPv4 DHCP and local DNS without leasing the Hue address, IPv6 routing, or mDNS forwarding."
  }

  assert {
    condition = (
      toset(keys(unifi_firewall_policy.iot_block)) == toset(flatten([
        for zone in ["CAPI Lab", "Dmz", "External", "Gateway", "Hotspot", "Internal", "Talos", "Tailscale API Router", "Vpn"] :
        ["to-${zone}", "from-${zone}"]
      ])) &&
      alltrue([for rule in unifi_firewall_policy.iot_block :
        rule.action == "BLOCK" && rule.enabled && rule.ip_version == "BOTH" && rule.protocol == "all" &&
        rule.connection_state_type == "ALL" && rule.source.matching_target == "ANY" && rule.destination.matching_target == "ANY"
      ]) &&
      keys(unifi_firewall_zone_policy_order.iot) == keys(unifi_firewall_policy.iot_block) &&
      alltrue([for pair, order in unifi_firewall_zone_policy_order.iot :
        reverse(order.before_predefined_ids)[0] == unifi_firewall_policy.iot_block[pair].id
      ])
    )
    error_message = "Every known routed peer needs an ordered dual-stack deny in each direction."
  }

  assert {
    condition = (
      toset(keys(unifi_firewall_policy.iot_allow)) == toset(["DHCP requests", "DHCP replies", "DNS requests", "DNS replies", "Hue web", "Hue NTP", "WAN replies"]) &&
      unifi_firewall_policy.iot_allow["DHCP requests"].destination.port == "67" &&
      unifi_firewall_policy.iot_allow["DHCP replies"].destination.port == "68" &&
      unifi_firewall_policy.iot_allow["DNS requests"].destination.port == "53" &&
      unifi_firewall_policy.iot_allow["Hue web"].source.ips[0] == "10.10.20.10/32" &&
      unifi_firewall_policy.iot_allow["Hue web"].destination.port == "80,443" &&
      unifi_firewall_policy.iot_allow["Hue NTP"].source.ips[0] == "10.10.20.10/32" &&
      unifi_firewall_policy.iot_allow["Hue NTP"].destination.port == "123" &&
      unifi_firewall_policy.iot_allow["WAN replies"].destination.ips[0] == "10.10.20.10/32" &&
      unifi_firewall_policy.iot_allow["WAN replies"].connection_state_type == "CUSTOM" &&
      toset(unifi_firewall_policy.iot_allow["WAN replies"].connection_states) == toset(["ESTABLISHED", "RELATED"]) &&
      length(unifi_firewall_zone_policy_order.iot["from-Internal"].before_predefined_ids) == 1 &&
      length(unifi_firewall_zone_policy_order.iot["to-External"].before_predefined_ids) == 3
    )
    error_message = "Without selected Hue clients, IoT permits only gateway DHCP/DNS and bridge-only WAN traffic ahead of the blocks."
  }
}

run "iot_allows_only_the_configured_hue_clients" {
  command = plan

  variables {
    iot_network_enabled = true
    iot_hue_client_ips  = ["192.0.2.10", "192.0.2.11"] # Home Assistant and one trusted phone.
  }

  assert {
    condition = (
      unifi_firewall_policy.iot_allow["Hue API"].protocol == "tcp" &&
      unifi_firewall_policy.iot_allow["Hue API"].source.zone_id == data.unifi_firewall_zone.capi_lab_peer["Internal"].id &&
      unifi_firewall_policy.iot_allow["Hue API"].source.matching_target == "IP" &&
      toset(unifi_firewall_policy.iot_allow["Hue API"].source.ips) == toset(["192.0.2.10/32", "192.0.2.11/32"]) &&
      unifi_firewall_policy.iot_allow["Hue API"].destination.zone_id == unifi_firewall_zone.iot[0].id &&
      unifi_firewall_policy.iot_allow["Hue API"].destination.matching_target == "IP" &&
      toset(unifi_firewall_policy.iot_allow["Hue API"].destination.ips) == toset(["10.10.20.10/32"]) &&
      unifi_firewall_policy.iot_allow["Hue API"].destination.port_matching_type == "SPECIFIC" &&
      unifi_firewall_policy.iot_allow["Hue API"].destination.port == "443" &&
      unifi_firewall_policy.iot_allow["Hue API replies"].protocol == "tcp" &&
      unifi_firewall_policy.iot_allow["Hue API replies"].source.zone_id == unifi_firewall_zone.iot[0].id &&
      unifi_firewall_policy.iot_allow["Hue API replies"].source.matching_target == "IP" &&
      toset(unifi_firewall_policy.iot_allow["Hue API replies"].source.ips) == toset(["10.10.20.10/32"]) &&
      unifi_firewall_policy.iot_allow["Hue API replies"].source.port_matching_type == "SPECIFIC" &&
      unifi_firewall_policy.iot_allow["Hue API replies"].source.port == "443" &&
      unifi_firewall_policy.iot_allow["Hue API replies"].destination.zone_id == data.unifi_firewall_zone.capi_lab_peer["Internal"].id &&
      unifi_firewall_policy.iot_allow["Hue API replies"].destination.matching_target == "IP" &&
      toset(unifi_firewall_policy.iot_allow["Hue API replies"].destination.ips) == toset(["192.0.2.10/32", "192.0.2.11/32"]) &&
      unifi_firewall_policy.iot_allow["Hue API replies"].connection_state_type == "CUSTOM" &&
      toset(unifi_firewall_policy.iot_allow["Hue API replies"].connection_states) == toset(["ESTABLISHED", "RELATED"]) &&
      unifi_firewall_zone_policy_order.iot["from-Internal"].before_predefined_ids == tolist([
        unifi_firewall_policy.iot_allow["Hue API"].id,
        unifi_firewall_policy.iot_block["from-Internal"].id,
      ]) &&
      unifi_firewall_zone_policy_order.iot["to-Internal"].before_predefined_ids == tolist([
        unifi_firewall_policy.iot_allow["Hue API replies"].id,
        unifi_firewall_policy.iot_block["to-Internal"].id,
      ])
    )
    error_message = "Only the selected Internal hosts may open Hue HTTPS, and only their replies may return."
  }
}

run "iot_rejects_a_hue_client_subnet" {
  command = plan

  variables {
    iot_network_enabled = true
    iot_hue_client_ips  = ["192.0.2.10", "192.0.2.0/24"]
  }

  expect_failures = [var.iot_hue_client_ips]
}
