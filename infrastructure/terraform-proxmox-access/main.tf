locals {
  pve1_provisioner_privileges = toset([
    "Datastore.AllocateSpace",
    "Datastore.AllocateTemplate",
    "Datastore.Audit",
    "SDN.Use",
    "Sys.AccessNetwork",
    "Sys.Audit",
    "Sys.Modify",
    "VM.Allocate",
    "VM.Audit",
    "VM.Config.CDROM",
    "VM.Config.CPU",
    "VM.Config.Cloudinit",
    "VM.Config.Disk",
    "VM.Config.HWType",
    "VM.Config.Memory",
    "VM.Config.Network",
    "VM.Config.Options",
    "VM.GuestAgent.Audit",
    "VM.PowerMgmt",
  ])

  pve1_token_acls = {
    root_auditor = {
      path      = "/"
      role_id   = "PVEAuditor"
      propagate = true
    }
    node = {
      path      = "/nodes/pve1"
      role_id   = "TerraformPve1Provisioner"
      propagate = true
    }
    iso_storage = {
      path      = "/storage/local"
      role_id   = "TerraformPve1Provisioner"
      propagate = true
    }
    vm_storage = {
      path      = "/storage/local-lvm"
      role_id   = "TerraformPve1Provisioner"
      propagate = true
    }
    talos_vlan = {
      path      = "/sdn/zones/localnetwork/vmbr0/110"
      role_id   = "TerraformPve1Provisioner"
      propagate = false
    }
    igd_mapping = {
      path      = "/mapping/pci/pve1-igd"
      role_id   = "PVEMappingUser"
      propagate = false
    }
  }

  pve1_vm_paths = {
    controlplane = "/vms/111"
    worker       = "/vms/112"
    bench        = "/vms/113"
  }
}

resource "proxmox_virtual_environment_role" "pve1_provisioner" {
  role_id    = "TerraformPve1Provisioner"
  privileges = local.pve1_provisioner_privileges

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_user_token" "pve1_apply" {
  user_id               = "terraform-prov@pve"
  token_name            = "pve1-apply"
  comment               = "Terraform pve1 foundation apply only"
  privileges_separation = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_acl" "pve1_apply" {
  for_each = local.pve1_token_acls

  path      = each.value.path
  role_id   = each.value.role_id
  token_id  = proxmox_user_token.pve1_apply.id
  propagate = each.value.propagate

  depends_on = [proxmox_virtual_environment_role.pve1_provisioner]

  lifecycle {
    prevent_destroy = true
  }
}

# Proxmox privilege-separated tokens require the backing user to have the
# same effective privileges. Keep these ACLs at the same narrow paths as the
# token ACLs instead of granting the user a broad root-level role.
resource "proxmox_acl" "pve1_user" {
  for_each = {
    for name, acl in local.pve1_token_acls : name => acl
    if name != "root_auditor"
  }

  path      = each.value.path
  role_id   = each.value.role_id
  user_id   = "terraform-prov@pve"
  propagate = each.value.propagate

  depends_on = [proxmox_virtual_environment_role.pve1_provisioner]

  lifecycle {
    prevent_destroy = true
  }
}

# The provider replaces ACLs when their path changes. Only VM grants are
# revocable; create the narrow grants before removing the old /vms grants.
resource "proxmox_acl" "pve1_vm_token" {
  for_each = local.pve1_vm_paths

  path      = each.value
  role_id   = proxmox_virtual_environment_role.pve1_provisioner.role_id
  token_id  = proxmox_user_token.pve1_apply.id
  propagate = false

  lifecycle {
    create_before_destroy = true
  }
}

resource "proxmox_acl" "pve1_vm_user" {
  for_each = local.pve1_vm_paths

  path      = each.value
  role_id   = proxmox_virtual_environment_role.pve1_provisioner.role_id
  user_id   = "terraform-prov@pve"
  propagate = false

  lifecycle {
    create_before_destroy = true
  }
}

moved {
  from = proxmox_acl.pve1_apply["vms"]
  to   = proxmox_acl.pve1_vm_token["controlplane"]
}

moved {
  from = proxmox_acl.pve1_user["vms"]
  to   = proxmox_acl.pve1_vm_user["controlplane"]
}

check "pve1_provisioner_privilege_safety" {
  assert {
    condition     = length(local.pve1_provisioner_privileges) == 19
    error_message = "The pve1 Terraform role must keep its reviewed privilege boundary."
  }
}

resource "proxmox_acl" "pve3_gpu_user" {
  path      = "/mapping/pci/pve3-gpu"
  role_id   = "PVEMappingUser"
  user_id   = "terraform-prov@pve"
  propagate = false
}

resource "proxmox_acl" "pve3_gpu_token" {
  path      = "/mapping/pci/pve3-gpu"
  role_id   = "PVEMappingUser"
  token_id  = "terraform-prov@pve!pve3-apply"
  propagate = false
}

resource "proxmox_acl" "pve3_tailscale_api_router_vlan_user" {
  path      = "/sdn/zones/localnetwork/vmbr0/113"
  role_id   = "PVESDNUser"
  user_id   = "terraform-prov@pve"
  propagate = false
}

resource "proxmox_acl" "pve3_tailscale_api_router_vlan_token" {
  path      = "/sdn/zones/localnetwork/vmbr0/113"
  role_id   = "PVESDNUser"
  token_id  = "terraform-prov@pve!pve3-apply"
  propagate = false
}
