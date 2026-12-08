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

resource "proxmox_virtual_environment_user" "terraform_provider" {
  provider = proxmox.pve2

  user_id = "terraform-prov@pve"
  comment = "Passwordless Terraform read-only provider account for pve2"
  enabled = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_acl" "terraform_provider_auditor" {
  provider = proxmox.pve2

  path      = "/"
  role_id   = "PVEAuditor"
  user_id   = proxmox_virtual_environment_user.terraform_provider.user_id
  propagate = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_acl" "terraform_probe_auditor" {
  provider = proxmox.pve2

  path      = "/"
  role_id   = "PVEAuditor"
  token_id  = "terraform-prov@pve!probe"
  propagate = true

  lifecycle {
    prevent_destroy = true
  }
}
