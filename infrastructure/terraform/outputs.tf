output "physical_hosts" {
  description = "Non-secret Proxmox host inventory."
  value       = local.physical_hosts
}

output "planned_nodes" {
  description = "Deterministic non-secret Talos VM topology."
  value       = local.cluster_nodes
}

output "proxmox_image_downloads" {
  description = "Talos ISO downloads managed by Terraform."
  value = [
    module.proxmox_pve1[0].image_download,
    module.proxmox_pve2[0].image_download,
    module.proxmox_pve3[0].image_download,
  ]
}

output "proxmox_vms" {
  description = "Non-secret projection of the Proxmox VM resources."
  value       = local.vm_state
}

output "talos_configuration_nodes" {
  description = "Nodes with generated Talos configuration."
  value       = sort(keys(data.talos_machine_configuration.node))
}

output "talos_bootstrap_node" {
  description = "Control-plane node used by the Talos bootstrap resource."
  value       = local.bootstrap_node_name
}

output "bench_vms" {
  description = "Disposable QuePaxa benchmark VMs."
  value = [
    module.bench_pve1.vm,
    module.bench_pve2.vm,
    module.bench_pve3.vm,
  ]
}
