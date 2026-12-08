variable "host" {
  type = object({
    proxmox_node     = string
    iso_datastore_id = string
    vm_datastore_id  = string
  })
}

variable "vm" {
  type = object({
    name         = string
    vm_id        = number
    address      = string
    mac_address  = string
    cpu_cores    = number
    memory_mb    = number
    disk_size_gb = number
  })
}

variable "image" {
  type = object({
    url       = string
    file_name = string
    sha512    = string
  })
}

variable "network" {
  type = object({
    bridge     = string
    vlan_id    = number
    mtu        = number
    prefix_len = number
    gateway    = string
  })
}

variable "ssh_public_keys" {
  type = list(string)
}
