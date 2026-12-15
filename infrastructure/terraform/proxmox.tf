locals {
  talos_iso_url       = data.talos_image_factory_urls.cluster.urls.iso
  talos_iso_file_name = "talos-${local.bom.talos_configuration_version}-amd64.iso"
}

module "proxmox_pve1" {
  source = "./modules/proxmox-host"

  providers = {
    proxmox = proxmox.pve1
  }

  host                = local.physical_hosts.pve1
  nodes               = local.nodes_by_host.pve1
  talos_iso_url       = local.talos_iso_url
  talos_iso_file_name = local.talos_iso_file_name
  bridge              = local.network.bridge
  vlan_id             = local.network.talos_vlan_id
  mtu                 = local.network.mtu
}

module "proxmox_pve2" {
  source = "./modules/proxmox-host"

  providers = {
    proxmox = proxmox.pve2
  }

  host                = local.physical_hosts.pve2
  nodes               = local.nodes_by_host.pve2
  talos_iso_url       = local.talos_iso_url
  talos_iso_file_name = local.talos_iso_file_name
  bridge              = local.network.bridge
  vlan_id             = local.network.talos_vlan_id
  mtu                 = local.network.mtu
}

module "proxmox_pve3" {
  source = "./modules/proxmox-host"

  providers = {
    proxmox = proxmox.pve3
  }

  host                = local.physical_hosts.pve3
  nodes               = local.nodes_by_host.pve3
  talos_iso_url       = local.talos_iso_url
  talos_iso_file_name = local.talos_iso_file_name
  bridge              = local.network.bridge
  vlan_id             = local.network.talos_vlan_id
  mtu                 = local.network.mtu
}

moved {
  from = module.proxmox_pve1[0]
  to   = module.proxmox_pve1
}

moved {
  from = module.proxmox_pve2[0]
  to   = module.proxmox_pve2
}

moved {
  from = module.proxmox_pve3[0]
  to   = module.proxmox_pve3
}
