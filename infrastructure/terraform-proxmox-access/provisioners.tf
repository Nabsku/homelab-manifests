locals {
  provisioners = {
    pve2 = {
      role_id    = "TerraformPve2Provisioner"
      privileges = local.provisioner_base_privileges
    }
    pve3 = {
      role_id    = "TerraformPve3Provisioner"
      privileges = setunion(local.provisioner_base_privileges, ["VM.GuestAgent.Unrestricted"])
    }
  }

  # The existing /vms grants cover all VMs, not just those on the named node.
  provisioner_grants = merge([
    for node, role in local.provisioners : {
      for name, path in {
        node        = "/nodes/${node}"
        iso_storage = "/storage/local"
        vm_storage  = "/storage/local-lvm"
        talos_vlan  = "/sdn/zones/localnetwork/vmbr0/110"
        vms         = "/vms"
        } : "${node}_${name}" => {
        node      = node
        path      = path
        role_id   = role.role_id
        propagate = name != "talos_vlan"
      }
    }
  ]...)
}

import {
  for_each = local.provisioners
  to       = proxmox_virtual_environment_role.provisioner[each.key]
  id       = each.value.role_id
}

resource "proxmox_virtual_environment_role" "provisioner" {
  for_each = local.provisioners

  role_id    = each.value.role_id
  privileges = each.value.privileges

  lifecycle {
    prevent_destroy = true
  }
}

import {
  for_each = local.provisioner_grants
  to       = proxmox_acl.provisioner_user[each.key]
  id       = "${each.value.path}?terraform-prov@pve?${each.value.role_id}"
}

resource "proxmox_acl" "provisioner_user" {
  for_each = local.provisioner_grants

  path      = each.value.path
  role_id   = proxmox_virtual_environment_role.provisioner[each.value.node].role_id
  user_id   = proxmox_virtual_environment_user.terraform_provider.user_id
  propagate = each.value.propagate

  lifecycle {
    prevent_destroy = true
  }
}

import {
  for_each = local.provisioner_grants
  to       = proxmox_acl.provisioner_token[each.key]
  id       = "${each.value.path}?terraform-prov@pve!${each.value.node}-apply?${each.value.role_id}"
}

resource "proxmox_acl" "provisioner_token" {
  for_each = local.provisioner_grants

  path      = each.value.path
  role_id   = proxmox_virtual_environment_role.provisioner[each.value.node].role_id
  token_id  = "terraform-prov@pve!${each.value.node}-apply"
  propagate = each.value.propagate

  lifecycle {
    prevent_destroy = true
  }
}

import {
  for_each = local.provisioners
  to       = proxmox_acl.provisioner_token_auditor[each.key]
  id       = "/?terraform-prov@pve!${each.key}-apply?PVEAuditor"
}

resource "proxmox_acl" "provisioner_token_auditor" {
  for_each = local.provisioners

  path      = "/"
  role_id   = "PVEAuditor"
  token_id  = "terraform-prov@pve!${each.key}-apply"
  propagate = true

  lifecycle {
    prevent_destroy = true
  }
}
