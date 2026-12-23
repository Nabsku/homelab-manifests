variable "kubernetes_identity" {
  description = "ZITADEL identifiers for Kubernetes. Null leaves API server authentication unchanged."
  type = object({
    project_id         = string
    org_id             = string
    native_client_id   = string
    exchange_client_id = optional(string)
  })
  default = {
    project_id         = "405254530482045809"
    org_id             = "388160477949133733"
    native_client_id   = "405254530582709193"
    exchange_client_id = "405254530599486321"
  }

  validation {
    condition = var.kubernetes_identity == null ? true : alltrue([
      for key, id in var.kubernetes_identity : key == "exchange_client_id" && id == null ? true : can(regex("^[1-9][0-9]*$", id))
    ]) && length(distinct(values(var.kubernetes_identity))) == 4
    error_message = "Provide distinct numeric project, organization, native client and optional exchange client IDs."
  }
}

locals {
  direct_login    = var.kubernetes_identity == null ? null : "(claims.client_id == '${var.kubernetes_identity.native_client_id}' && has(claims.azp) && claims.azp == claims.client_id && claims.client_id in claims.aud && has(claims.at_hash))"
  delegated_login = try(var.kubernetes_identity.exchange_client_id, null) == null ? "false" : "(claims.client_id == '${var.kubernetes_identity.exchange_client_id}' && size(claims.aud) == 1)"
  oidc_roles      = var.kubernetes_identity == null ? null : "claims['urn:zitadel:iam:org:project:${var.kubernetes_identity.project_id}:roles']"
  oidc_authentication = var.kubernetes_identity == null ? null : {
    apiVersion = "apiserver.config.k8s.io/v1"
    kind       = "AuthenticationConfiguration"
    jwt = [{
      issuer = {
        url       = "https://zitadel.apps.homeops.wahner.dev"
        audiences = [var.kubernetes_identity.project_id]
      }
      claimValidationRules = [
        { expression = "${local.direct_login} || ${local.delegated_login}" },
      ]
      claimMappings = {
        username = { expression = "(${local.direct_login} ? 'zitadel:' : 'zitadel-delegated:') + claims.sub" }
        groups = {
          expression = "dyn(${local.oidc_roles}).filter(r, r.startsWith('homelab-') && '${var.kubernetes_identity.org_id}' in ${local.oidc_roles}[r]).map(r, (${local.direct_login} ? 'zitadel:' : 'zitadel-delegated:') + r)"
        }
      }
      userValidationRules = [{ expression = "size(user.groups) > 0" }]
    }]
  }
  oidc_authentication_patch = var.kubernetes_identity == null ? [] : [yamlencode({
    machine = {
      files = [{
        path        = "/var/lib/kubernetes-oidc/authentication.yaml"
        permissions = 420
        op          = "create"
        content     = yamlencode(local.oidc_authentication)
      }]
    }
    cluster = {
      apiServer = {
        extraArgs = { authentication-config = "/etc/kubernetes-oidc/authentication.yaml" }
        extraVolumes = [{
          hostPath  = "/var/lib/kubernetes-oidc"
          mountPath = "/etc/kubernetes-oidc"
          readonly  = true
        }]
      }
    }
  })]
}
