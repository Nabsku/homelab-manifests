provider "proxmox" {
  endpoint  = var.proxmox_bootstrap_endpoint
  api_token = var.proxmox_bootstrap_api_token
  insecure  = var.proxmox_insecure_tls
}
