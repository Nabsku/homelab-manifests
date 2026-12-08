# homelab-proxmox-access shares its state with this workspace.
data "tfe_outputs" "proxmox_access" {
  organization = "nabsku"
  workspace    = "homelab-proxmox-access"
}

provider "proxmox" {
  alias     = "pve1"
  endpoint  = "https://${local.physical_hosts.pve1.management_ip}:8006/api2/json"
  api_token = data.tfe_outputs.proxmox_access.values.pve1_apply_token_value
  insecure  = var.proxmox_insecure_tls
}

provider "tfe" {
  hostname = "app.eu.terraform.io"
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
