terraform {
  required_version = ">= 1.17.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.125.2"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "0.12.0"
    }
    tfe = {
      source  = "hashicorp/tfe"
      version = "0.84.0"
    }
  }
}
