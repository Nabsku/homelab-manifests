variable "state_passphrase" {
  description = "Passphrase for this root's OpenTofu state and plan encryption."
  type        = string
  sensitive   = true
  nullable    = false
}

variable "proxmox_endpoint" {
  description = "HTTPS URL of the Proxmox API, with its CA in the operator's trust store."
  type        = string
  nullable    = false

  validation {
    condition     = startswith(var.proxmox_endpoint, "https://")
    error_message = "The Proxmox API endpoint must use HTTPS."
  }
}

variable "proxmox_api_token" {
  description = "Authorized Proxmox API token supplied out of band."
  type        = string
  sensitive   = true
  nullable    = false
}

variable "vm" {
  description = "Verified Proxmox placement and trusted LAN. Set vlan_id to null only for a verified native LAN."
  type = object({
    id                  = number
    node_name           = string
    pool_id             = string
    vm_datastore_id     = string
    import_datastore_id = string
    bridge              = string
    vlan_id             = number
  })
  nullable = false

  validation {
    condition = try(
      var.vm.id == floor(var.vm.id) && var.vm.id >= 100 && var.vm.id <= 999999999 &&
      alltrue([for value in [var.vm.node_name, var.vm.pool_id, var.vm.vm_datastore_id, var.vm.import_datastore_id, var.vm.bridge] : trimspace(value) != ""]),
      false
    )
    error_message = "Set a valid Proxmox VM ID and non-empty placement identifiers."
  }

  validation {
    condition     = var.vm.vlan_id == null ? true : var.vm.vlan_id == floor(var.vm.vlan_id) && var.vm.vlan_id >= 1 && var.vm.vlan_id <= 4094
    error_message = "Set vlan_id to a VLAN tag between 1 and 4094, or explicitly select the native LAN with null."
  }
}

variable "start" {
  description = "Connect and start the VM, and enable autostart, after reviewing its trusted LAN placement."
  type        = bool
  default     = false
  nullable    = false
}

variable "backup" {
  description = "Optional dedicated backup job. Set the approved off-host datastore, schedule and snapshot count. Leave null if an existing job covers HAOS."
  type = object({
    datastore_id = string
    schedule     = string
    keep_last    = number
  })
  default = null

  validation {
    condition = var.backup == null ? true : try(
      trimspace(var.backup.datastore_id) != "" && trimspace(var.backup.schedule) != "" &&
      var.backup.keep_last >= 1 && var.backup.keep_last == floor(var.backup.keep_last),
      false
    )
    error_message = "A dedicated backup job needs a datastore, schedule and positive integer retention."
  }
}
