locals {
  pool_roles = {
    pve1 = proxmox_virtual_environment_role.pve1_provisioner.role_id
    pve2 = proxmox_virtual_environment_role.provisioner["pve2"].role_id
    pve3 = proxmox_virtual_environment_role.provisioner["pve3"].role_id
  }
}

resource "proxmox_virtual_environment_pool" "foundation" {
  for_each = local.pool_roles

  pool_id = "terraform-${each.key}"

  lifecycle {
    prevent_destroy = true
  }
}

# Privilege-separated tokens need the same pool grant on their backing user.
resource "proxmox_acl" "pool_user" {
  for_each = local.pool_roles

  path      = "/pool/${proxmox_virtual_environment_pool.foundation[each.key].pool_id}"
  role_id   = each.value
  user_id   = proxmox_virtual_environment_user.terraform_provider.user_id
  propagate = true
}

resource "proxmox_acl" "pool_token" {
  for_each = local.pool_roles

  path      = "/pool/${proxmox_virtual_environment_pool.foundation[each.key].pool_id}"
  role_id   = each.value
  token_id  = "${proxmox_virtual_environment_user.terraform_provider.user_id}!${each.key}-apply"
  propagate = true
}

# Explicit grants override inherited Pool.Audit. The provider reads pool
# membership when refreshing VMs, even when it created them in that pool.
resource "proxmox_acl" "pool_audit_user" {
  for_each = local.pool_roles

  path      = "/pool/${proxmox_virtual_environment_pool.foundation[each.key].pool_id}"
  role_id   = "PVEPoolUser"
  user_id   = proxmox_virtual_environment_user.terraform_provider.user_id
  propagate = false
}

resource "proxmox_acl" "pool_audit_token" {
  for_each = local.pool_roles

  path      = "/pool/${proxmox_virtual_environment_pool.foundation[each.key].pool_id}"
  role_id   = "PVEPoolUser"
  token_id  = "${proxmox_virtual_environment_user.terraform_provider.user_id}!${each.key}-apply"
  propagate = false
}
