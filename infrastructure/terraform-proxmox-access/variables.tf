variable "proxmox_bootstrap_endpoint" {
  description = "Proxmox API endpoint used only by the isolated access bootstrap workspace."
  type        = string
  default     = "https://192.168.4.21:8006/api2/json"
}

variable "proxmox_bootstrap_api_token" {
  description = "Privileged bootstrap token supplied only through TF_VAR_proxmox_bootstrap_api_token. It is never committed."
  type        = string
  sensitive   = true
  nullable    = false
}

variable "proxmox_insecure_tls" {
  description = "Explicit opt-out from Proxmox TLS verification. Keep false."
  type        = bool
  default     = false
}
