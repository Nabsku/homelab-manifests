terraform {
  required_version = ">= 1.13.0"

  required_providers {
    infisical = {
      source  = "infisical/infisical"
      version = "0.20.32"
    }
  }
}

# GitHub OIDC authenticates the provisioner independently of managed identities.
provider "infisical" {}

variable "project_id" {
  type = string
}

module "organization" {
  source = "./modules/organization"

  projects = {
    homelab = { id = var.project_id, slug = "homelab-x-im5" }
  }

  folders = {
    write_check = { project = "homelab", environment = "prod", path = "/", name = "tofu-verified-59a83c2" }
  }

  identities = {
    eso = {
      project               = "homelab"
      name                  = "homelab-eso-jwt"
      role                  = "no-access"
      has_delete_protection = true
    }
  }

  jwt_auth = {
    eso = {
      public_keys = [trimspace(file("${path.module}/issuer-public.pem"))]
      issuer      = "https://10.10.10.10:6443"
      subject     = "system:serviceaccount:external-secrets:infisical-jwt"
      # Infisical Cloud rejects Kubernetes array audiences when bound (#475).
      audiences = []
      ttl       = 600
    }
  }

  grants = {
    eso = {
      project  = "homelab"
      identity = "eso"
      slug     = "kubernetes-secrets-read-only"
      permissions = [{
        action  = ["describeSecret", "readValue"]
        subject = "secrets"
        conditions = jsonencode({
          environment = { "$eq" = "prod" }
          secretPath  = { "$glob" = "/kubernetes/**" }
        })
      }]
    }
  }
}

moved {
  from = infisical_project_scoped_identity.eso
  to   = module.organization.infisical_project_scoped_identity.this["eso"]
}

moved {
  from = infisical_identity_jwt_auth.eso
  to   = module.organization.infisical_identity_jwt_auth.this["eso"]
}

moved {
  from = infisical_project_identity_specific_privilege.eso
  to   = module.organization.infisical_project_identity_specific_privilege.this["eso"]
}
