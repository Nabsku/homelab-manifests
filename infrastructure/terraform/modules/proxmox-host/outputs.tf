output "image_download" {
  value = {
    id        = proxmox_download_file.talos_iso.id
    node_name = proxmox_download_file.talos_iso.node_name
    file_name = proxmox_download_file.talos_iso.file_name
  }
}

output "vms" {
  value = {
    for name, vm in proxmox_virtual_environment_vm.node : name => {
      node_name      = vm.node_name
      vm_id          = vm.vm_id
      bridge         = vm.network_device[0].bridge
      vlan_id        = vm.network_device[0].vlan_id
      mtu            = vm.network_device[0].mtu
      mac_address    = vm.network_device[0].mac_address
      ipv4_addresses = vm.ipv4_addresses
    }
  }
}
