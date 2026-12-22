variable "host" {
  type = object({
    proxmox_node     = string
    iso_datastore_id = string
    vm_datastore_id  = string
  })
}

variable "nodes" {
  type = map(object({
    role           = string
    vm_id          = number
    address        = string
    mac_address    = string
    cpu_cores      = number
    memory_mb      = number
    disk_size_gb   = number
    longhorn       = optional(bool, false)
    local_lvm      = optional(bool, false)
    disk_boot_only = optional(bool, false)
    empty_cdrom    = optional(bool, false)
    pci_mapping    = optional(string)
    pci_rom_file   = optional(string)
  }))
}

variable "talos_iso_url" {
  type = string
}

variable "talos_iso_file_name" {
  type = string
}

variable "bridge" {
  type = string
}

variable "vlan_id" {
  type = number
}

variable "mtu" {
  type = number
}
