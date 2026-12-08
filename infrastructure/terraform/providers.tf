locals {
  # Keep the provider fail-closed when the required pve1 token is absent.
  pve1_disabled_credential = "disabled@pve!disabled=disabled"
}

provider "proxmox" {
  alias     = "pve1"
  endpoint  = "https://${local.physical_hosts.pve1.management_ip}:8006/api2/json"
  api_token = lookup(var.proxmox_api_tokens, "pve1", local.pve1_disabled_credential)
  insecure  = var.proxmox_insecure_tls
}

provider "proxmox" {
  alias     = "pve2"
  endpoint  = "https://${local.physical_hosts.pve2.management_ip}:8006/api2/json"
  api_token = lookup(var.proxmox_api_tokens, "pve2", null)
  insecure  = var.proxmox_insecure_tls
}

provider "proxmox" {
  alias     = "pve3"
  endpoint  = "https://${local.physical_hosts.pve3.management_ip}:8006/api2/json"
  api_token = lookup(var.proxmox_api_tokens, "pve3", null)
  insecure  = var.proxmox_insecure_tls
}
