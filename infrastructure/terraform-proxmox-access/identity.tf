import {
  to = proxmox_virtual_environment_user.terraform_provider
  id = "terraform-prov@pve"
}

import {
  to = proxmox_acl.terraform_provider_auditor
  id = "/?terraform-prov@pve?PVEAuditor"
}

import {
  to = proxmox_acl.terraform_probe_auditor
  id = "/?terraform-prov@pve!probe?PVEAuditor"
}

resource "proxmox_virtual_environment_user" "terraform_provider" {
  user_id = "terraform-prov@pve"
  comment = "Passwordless Terraform read-only provider account for pve2"
  enabled = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_acl" "terraform_provider_auditor" {
  path      = "/"
  role_id   = "PVEAuditor"
  user_id   = proxmox_virtual_environment_user.terraform_provider.user_id
  propagate = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "proxmox_acl" "terraform_probe_auditor" {
  path      = "/"
  role_id   = "PVEAuditor"
  token_id  = "terraform-prov@pve!probe"
  propagate = true

  lifecycle {
    prevent_destroy = true
  }
}
