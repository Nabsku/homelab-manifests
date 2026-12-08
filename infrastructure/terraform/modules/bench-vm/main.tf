resource "proxmox_download_file" "image" {
  node_name           = var.host.proxmox_node
  datastore_id        = var.host.iso_datastore_id
  content_type        = "import"
  url                 = var.image.url
  file_name           = var.image.file_name
  checksum            = var.image.sha512
  checksum_algorithm  = "sha512"
  overwrite           = false
  overwrite_unmanaged = false
  upload_timeout      = 1800
}

# Disposable benchmark VM: unlike the Talos nodes it carries no deletion
# protection, so removing it from the topology destroys it.
# Keep it stopped so foundation applies do not start an idle benchmark.
resource "proxmox_virtual_environment_vm" "bench" {
  node_name           = var.host.proxmox_node
  vm_id               = var.vm.vm_id
  name                = var.vm.name
  description         = "Debian benchmark VM ${var.vm.address}; managed by Terraform"
  tags                = ["managed-by-terraform", "bench"]
  machine             = "q35"
  started             = false
  stop_on_destroy     = true
  reboot_after_update = false
  scsi_hardware       = "virtio-scsi-single"

  agent {
    enabled = false
  }

  cpu {
    cores   = var.vm.cpu_cores
    sockets = 1
    type    = "host"
  }

  memory {
    dedicated = var.vm.memory_mb
    floating  = 0
  }

  disk {
    datastore_id = var.host.vm_datastore_id
    interface    = "scsi0"
    import_from  = proxmox_download_file.image.id
    file_format  = "raw"
    size         = var.vm.disk_size_gb
    discard      = "on"
    iothread     = true
    ssd          = true
  }

  initialization {
    datastore_id = var.host.vm_datastore_id

    ip_config {
      ipv4 {
        address = "${var.vm.address}/${var.network.prefix_len}"
        gateway = var.network.gateway
      }
    }

    dns {
      servers = [var.network.gateway]
    }

    user_account {
      username = "debian"
      keys     = var.ssh_public_keys
    }
  }

  # Provider 0.111.1 models network_device as a fully populated object: the
  # deprecated enabled key remains schema-required until the provider removes it.
  network_device = [{
    bridge       = var.network.bridge
    disconnected = false
    enabled      = true
    firewall     = true
    mac_address  = var.vm.mac_address
    model        = "virtio"
    mtu          = var.network.mtu
    queues       = 0
    rate_limit   = 0
    trunks       = ""
    vlan_id      = var.network.vlan_id
  }]

  operating_system {
    type = "l26"
  }

  serial_device {
    device = "socket"
  }
}
