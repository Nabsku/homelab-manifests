output "vm" {
  description = "Non-secret projection of the benchmark VM."
  value = {
    name      = proxmox_virtual_environment_vm.bench.name
    vm_id     = proxmox_virtual_environment_vm.bench.vm_id
    node_name = proxmox_virtual_environment_vm.bench.node_name
    address   = var.vm.address
  }
}
