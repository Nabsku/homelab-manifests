resource "proxmox_download_file" "talos_iso" {
  node_name           = var.host.proxmox_node
  datastore_id        = var.host.iso_datastore_id
  content_type        = "iso"
  url                 = var.talos_iso_url
  file_name           = var.talos_iso_file_name
  overwrite           = false
  overwrite_unmanaged = false
  upload_timeout      = 1800

  # Existing nodes can keep their installed Talos ISO. Machine configuration
  # changes are applied through the Talos resource below; replacing an ISO
  # would require datastore delete permission and is unnecessary here.
  lifecycle {
    ignore_changes = [url]
  }
}

resource "proxmox_virtual_environment_vm" "node" {
  for_each = var.nodes

  node_name           = var.host.proxmox_node
  vm_id               = each.value.vm_id
  pool_id             = "terraform-${var.host.proxmox_node}"
  name                = each.key
  description         = "Talos ${each.value.role} ${each.value.address}; managed by Terraform"
  tags                = ["managed-by-terraform", "talos", each.value.role]
  bios                = "ovmf"
  machine             = "q35"
  keyboard_layout     = "en-us"
  started             = true
  protection          = true
  stop_on_destroy     = true
  reboot_after_update = false
  scsi_hardware       = "virtio-scsi-single"
  boot_order          = each.value.disk_boot_only ? ["scsi0"] : ["scsi0", "ide3"]

  agent {
    enabled = true
    trim    = true
    type    = "virtio"

    # Disk-only VMs have no guest agent until the operator installs Talos.
    dynamic "wait_for_ip" {
      for_each = each.value.disk_boot_only ? [true] : []
      content {
        disabled = true
      }
    }
  }

  cpu {
    cores   = each.value.cpu_cores
    flags   = []
    sockets = 1
    type    = "host"
  }

  memory {
    dedicated = each.value.memory_mb
    floating  = 0
    shared    = 0
  }

  disk {
    datastore_id = var.host.vm_datastore_id
    interface    = "scsi0"
    file_format  = "raw"
    size         = each.value.disk_size_gb
    discard      = "on"
    iothread     = true
    ssd          = true
  }

  dynamic "disk" {
    for_each = each.value.longhorn ? ["virtio0", "virtio1"] : []
    content {
      datastore_id = var.host.vm_datastore_id
      interface    = disk.value
      file_format  = "raw"
      size         = 200
      discard      = "on"
      iothread     = true
    }
  }

  # One claim per database (5 + 5 + 10 + 20 GiB), plus LVM metadata and rounding.
  dynamic "disk" {
    for_each = each.value.local_lvm ? [true] : []
    content {
      datastore_id = var.host.vm_datastore_id
      interface    = "virtio2"
      serial       = "local-lvm-${each.value.vm_id}"
      file_format  = "raw"
      size         = 41
      discard      = "on"
      iothread     = true
    }
  }

  efi_disk {
    datastore_id      = var.host.vm_datastore_id
    file_format       = "raw"
    type              = "4m"
    pre_enrolled_keys = false
  }

  dynamic "cdrom" {
    # Keep an existing empty drive without mounting installation media.
    for_each = each.value.empty_cdrom ? ["none"] : each.value.disk_boot_only ? [] : [proxmox_download_file.talos_iso.id]
    content {
      file_id   = cdrom.value
      interface = "ide3"
    }
  }

  # Provider 0.111.1 models network_device as a fully populated object: the
  # deprecated enabled key remains schema-required until the provider removes it.
  network_device = [{
    bridge       = var.bridge
    disconnected = false
    enabled      = true
    firewall     = true
    mac_address  = each.value.mac_address
    model        = "virtio"
    mtu          = var.mtu
    queues       = 2
    rate_limit   = 0
    trunks       = ""
    vlan_id      = var.vlan_id
  }]

  operating_system {
    type = "l26"
  }

  serial_device {
    device = "socket"
  }

  vga {
    type = "serial0"
  }

  dynamic "hostpci" {
    for_each = each.value.pci_mapping == null ? [] : [each.value.pci_mapping]
    content {
      device   = "hostpci0"
      mapping  = hostpci.value
      pcie     = true
      rombar   = each.value.pci_rom_file != null
      rom_file = each.value.pci_rom_file
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
