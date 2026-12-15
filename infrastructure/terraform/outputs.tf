output "physical_hosts" {
  description = "Non-secret Proxmox host inventory."
  value       = local.physical_hosts
}

output "planned_nodes" {
  description = "Deterministic non-secret Talos VM topology."
  value       = local.nodes
}

output "proxmox_image_downloads" {
  description = "Talos ISO downloads managed by Terraform."
  value = [
    module.proxmox_pve1.image_download,
    module.proxmox_pve2.image_download,
    module.proxmox_pve3.image_download,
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
