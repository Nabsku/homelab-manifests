module "pve2_adoption" {
  source = "../modules/proxmox-adoption"

  providers = {
    proxmox.pve2 = proxmox.pve2
  }
}
