resource "proxmox_download_file" "tailscale_api_router_image" {
  provider            = proxmox.pve3
  node_name           = local.physical_hosts.pve3.proxmox_node
  datastore_id        = local.physical_hosts.pve3.iso_datastore_id
  content_type        = "import"
  url                 = "https://cloud.debian.org/images/cloud/trixie/20261116-2664/debian-13-genericcloud-amd64-20261116-2664.qcow2"
  file_name           = "tailscale-api-router-debian-13-amd64-20261116-2664.qcow2"
  checksum            = "37cb32b320820417eb04b335afcf489bfb4cecce4a957190d09cb2bffbe02b56a1cadd62d78c6ead92aa7839d5ea65e4260f994bbb4b54490df59fdf11ee1d97"
  checksum_algorithm  = "sha512"
  overwrite           = false
  overwrite_unmanaged = false
}

resource "proxmox_virtual_environment_vm" "tailscale_api_router" {
  provider            = proxmox.pve3
  node_name           = local.physical_hosts.pve3.proxmox_node
  vm_id               = 135
  pool_id             = "terraform-${local.physical_hosts.pve3.proxmox_node}"
  name                = "tailscale-api-router"
  description         = "Dedicated router for the native Kubernetes API; managed by Terraform"
  tags                = ["managed-by-terraform", "tailscale-api-router"]
  machine             = "q35"
  scsi_hardware       = "virtio-scsi-single"
  boot_order          = ["scsi0"]
  reboot_after_update = false
  # Verify the UniFi zone and ordered policies before the first boot.
  started = true
  on_boot = false

  cpu {
    cores = 1
    type  = "host"
  }

  memory {
    dedicated = 1024
    floating  = 0
  }

  disk {
    datastore_id = local.physical_hosts.pve3.vm_datastore_id
    interface    = "scsi0"
    import_from  = proxmox_download_file.tailscale_api_router_image.id
    file_format  = "raw"
    size         = 8
  }

  # The separate UniFi root owns this VLAN and its gateway policy.
  network_device = [{
    bridge       = local.network.bridge
    disconnected = false
    enabled      = true
    firewall     = false
    mac_address  = "02:00:00:00:03:15"
    model        = "virtio"
    mtu          = local.network.mtu
    queues       = 0
    rate_limit   = 0
    trunks       = ""
    vlan_id      = 113
  }]

  initialization {
    datastore_id = local.physical_hosts.pve3.vm_datastore_id

    ip_config {
      ipv4 {
        address = "10.10.13.2/29"
        gateway = "10.10.13.1"
      }
    }

    dns {
      servers = ["10.10.13.1"]
    }

    user_account {
      username = "debian"
      keys     = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILtbLjDiHjfsThyt3Gtw7kzcnjKJxUCOfi74xQfujSaK"]
    }
  }

  operating_system {
    type = "l26"
  }

  serial_device {
    device = "socket"
  }

  vga {
    type = "serial0"
  }

  lifecycle {
    prevent_destroy = true
  }
}
