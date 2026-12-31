provider "proxmox" {
  endpoint = var.proxmox_endpoint
  insecure = false
  # The provider reads PROXMOX_VE_API_TOKEN directly from the runner environment.
}

locals {
  image      = jsondecode(file("${path.module}/../../platform/burrito-services/home-assistant/image.json"))
  image_name = "haos_ova-${local.image.version}.qcow2"
}

# This seed is only for first boot. HAOS manages subsequent OS upgrades.
resource "proxmox_virtual_environment_file" "haos" {
  node_name    = var.vm.node_name
  datastore_id = var.vm.import_datastore_id
  content_type = "import"
  overwrite    = false

  source_file {
    path     = "/haos-image/${local.image_name}"
    checksum = local.image.qcow2_sha256
  }
}

resource "proxmox_virtual_environment_vm" "haos" {
  node_name           = var.vm.node_name
  vm_id               = var.vm.id
  pool_id             = var.vm.pool_id
  name                = "home-assistant-os"
  tags                = ["managed-by-terraform", "home-assistant"]
  bios                = "ovmf"
  machine             = "q35"
  scsi_hardware       = "virtio-scsi-single"
  boot_order          = ["scsi0"]
  started             = var.start
  on_boot             = var.start
  protection          = true
  reboot_after_update = false

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 4096
    floating  = 0
  }

  efi_disk {
    datastore_id      = var.vm.vm_datastore_id
    file_format       = "raw"
    type              = "4m"
    pre_enrolled_keys = false
  }

  disk {
    datastore_id = var.vm.vm_datastore_id
    interface    = "scsi0"
    file_format  = "raw"
    import_from  = proxmox_virtual_environment_file.haos.id
    size         = 32
    backup       = true
  }

  # Leave MAC allocation to Proxmox and keep DHCP in the guest.
  network_device = [{
    bridge       = var.vm.bridge
    disconnected = !var.start
    enabled      = null
    firewall     = true
    mac_address  = null
    model        = "virtio"
    mtu          = 0
    queues       = 0
    rate_limit   = 0
    trunks       = ""
    vlan_id      = coalesce(var.vm.vlan_id, 0)
  }]

  agent {
    enabled = true

    wait_for_ip {
      disabled = true
    }
  }

  operating_system {
    type = "l26"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_backup_job" "haos" {
  count    = var.backup == null ? 0 : 1
  id       = "home-assistant-os"
  node     = var.vm.node_name
  vmid     = [tostring(proxmox_virtual_environment_vm.haos.vm_id)]
  schedule = var.backup.schedule
  storage  = var.backup.datastore_id
  mode     = "snapshot"
  enabled  = var.start

  prune_backups = {
    keep-last = tostring(var.backup.keep_last)
  }
}
