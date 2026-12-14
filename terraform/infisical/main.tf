terraform {
  required_version = ">= 1.13.0"

  required_providers {
    infisical = {
      source  = "infisical/infisical"
      version = "0.20.32"
    }
  }
}

# GitHub OIDC authenticates the provisioning identity, not the ESO identity.
provider "infisical" {}

variable "project_id" {
  type = string
}

variable "eso_identity_id" {
  type = string
}

variable "eso_privilege_id" {
  type = string
}

import {
  to = infisical_project_scoped_identity.eso
  id = "${var.project_id},${var.eso_identity_id}"
}

resource "infisical_project_scoped_identity" "eso" {
  project_id            = var.project_id
  name                  = "homelab-eso-jwt"
  roles                 = [{ role_slug = "no-access" }]
  has_delete_protection = true
}

import {
  to = infisical_identity_jwt_auth.eso
  id = var.eso_identity_id
}

resource "infisical_identity_jwt_auth" "eso" {
  identity_id        = infisical_project_scoped_identity.eso.id
  configuration_type = "static"
  public_keys        = [trimspace(file("${path.module}/issuer-public.pem"))]
  bound_issuer       = "https://10.10.10.10:6443"
  bound_subject      = "system:serviceaccount:external-secrets:infisical-jwt"
  # Infisical Cloud rejects Kubernetes array audiences when bound (#475).
  bound_audiences      = []
  access_token_ttl     = 600
  access_token_max_ttl = 600
}

import {
  to = infisical_project_identity_specific_privilege.eso
  id = "${var.project_id},${var.eso_identity_id},${var.eso_privilege_id}"
}

resource "infisical_project_identity_specific_privilege" "eso" {
  project_slug = "homelab-x-im5"
  identity_id  = infisical_project_scoped_identity.eso.id
  slug         = "kubernetes-secrets-read-only"
  is_temporary = false

  permissions_v2 = [{
    action  = ["describeSecret", "readValue"]
    subject = "secrets"
    conditions = jsonencode({
      environment = { "$eq" = "prod" }
      secretPath  = { "$glob" = "/kubernetes/**" }
    })
  }]
}
