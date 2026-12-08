terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.125.1"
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
