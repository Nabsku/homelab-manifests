variable "proxmox_api_tokens" {
  description = "Proxmox API tokens for pve1, pve2 and pve3, supplied out of band through TF_VAR_proxmox_api_tokens."
  type        = map(string)
  sensitive   = true
  default     = {}
}

variable "proxmox_insecure_tls" {
  description = "Disable Proxmox TLS certificate verification for this private homelab endpoint."
  type        = bool
  default     = true
}
