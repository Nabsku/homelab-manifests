terraform {
  required_version = ">= 1.17.0"

  required_providers {
    proxmox = {
      source                = "bpg/proxmox"
      version               = ">= 0.125.1"
      configuration_aliases = [proxmox.pve2]
    }
  }
}
