resource "proxmox_network_linux_bridge" "pve2_vmbr0" {
  provider = proxmox.pve2

  node_name = "pve2"
  name      = "vmbr0"
  address   = "192.168.4.22/24"
  gateway   = "192.168.4.1"
  ports     = ["nic0"]
  autostart = true

  vlan_aware = true
  vids       = "110"

  lifecycle {
    prevent_destroy = true
  }
}

# The Proxmox access root imports these cluster-wide identities and grants.
removed {
  from = proxmox_virtual_environment_user.terraform_provider

  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_acl.terraform_provider_auditor

  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_acl.terraform_probe_auditor

  lifecycle {
    destroy = false
  }
}
