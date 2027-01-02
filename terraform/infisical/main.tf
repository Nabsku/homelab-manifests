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

locals {
  homelab_slug = "homelab-x-im5"
  oidc_folders = jsondecode(file("${path.module}/../zitadel/oidc-folders.json"))
  oidc_permissions = concat([for app, folder in local.oidc_folders : {
    action  = ["describeSecret", "create", "edit", "delete"]
    subject = "secrets"
    conditions = jsonencode({
      environment = { "$eq" = "prod" }
      secretPath  = { "$eq" = "/kubernetes/${folder}" }
      secretName  = { "$in" = [for field in(app == "paperless" ? ["ID"] : ["ID", "SECRET"]) : "${upper(app)}_OIDC_CLIENT_${field}"] }
    })
    }], [{
    action  = ["describeSecret", "create", "edit"]
    subject = "secrets"
    conditions = jsonencode({
      environment = { "$eq" = "prod" }
      secretPath  = { "$eq" = "/kubernetes/${local.oidc_folders.grafana}" }
      secretName  = { "$in" = ["GRAFANA_MONITORING_PROJECT_ID"] }
    })
  }])
}

module "organization" {
  source = "./modules/organization"

  projects = {
    homelab = { id = var.project_id, slug = local.homelab_slug }
  }

  folders = {
    kubernetes_mcp = { project = "homelab", environment = "prod", name = "KubernetesMCP", path = "/kubernetes" }
    executor       = { project = "homelab", environment = "prod", name = "Executor", path = "/kubernetes" }
  }

  identities = {
    zitadel_writer = {
      project = "homelab"
      name    = "homelab-zitadel-writer"
    }
    eso = {
      project               = "homelab"
      name                  = "homelab-eso-jwt"
      role                  = "no-access"
      has_delete_protection = true
    }
  }

  universal_auth = {
    zitadel_writer = { ttl = 600 }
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

  grants = local.grants
}

locals {
  grants = {
    zitadel_writer = {
      project     = "homelab"
      identity    = "zitadel_writer"
      slug        = "zitadel-oidc-writer"
      permissions = local.oidc_permissions
    }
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
    executor_push = {
      project  = "homelab"
      identity = "eso"
      slug     = "executor-push"
      permissions = [{
        action  = ["create"]
        subject = "secrets"
        conditions = jsonencode({
          environment = { "$eq" = "prod" }
          secretPath  = { "$eq" = "/kubernetes/Executor" }
          secretName  = { "$in" = ["EXECUTOR_ORGANIZATION", "EXECUTOR_ACCESS_TOKEN"] }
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
