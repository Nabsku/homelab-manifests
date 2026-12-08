variable "proxmox_api_tokens" {
  description = "Per-host Proxmox API tokens supplied out of band through TF_VAR_proxmox_api_tokens."
  type        = map(string)
  sensitive   = true
  default     = {}
}

variable "proxmox_insecure_tls" {
  description = "Disable Proxmox TLS certificate verification for this private homelab endpoint."
  type        = bool
  default     = true
}
