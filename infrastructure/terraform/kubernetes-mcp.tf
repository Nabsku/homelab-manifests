variable "kubernetes_mcp_identity" {
  description = "ZITADEL identifiers for Kubernetes MCP. Null leaves API server authentication unchanged."
  type = object({
    project_id         = string
    org_id             = string
    exchange_client_id = string
  })
  default = null

  validation {
    condition = var.kubernetes_mcp_identity == null ? true : alltrue([
      for id in values(var.kubernetes_mcp_identity) : can(regex("^[0-9]+$", id))
    ]) && length(distinct(values(var.kubernetes_mcp_identity))) == 3
    error_message = "Provide distinct numeric project, organization and exchange client IDs."
  }
}

locals {
  mcp_roles = var.kubernetes_mcp_identity == null ? null : "claims['urn:zitadel:iam:org:project:${var.kubernetes_mcp_identity.project_id}:roles']"
  mcp_authentication = var.kubernetes_mcp_identity == null ? null : {
    apiVersion = "apiserver.config.k8s.io/v1"
    kind       = "AuthenticationConfiguration"
    jwt = [{
      issuer = {
        url       = "https://zitadel.apps.homeops.wahner.dev"
        audiences = [var.kubernetes_mcp_identity.project_id]
      }
      claimValidationRules = [
        { claim = "client_id", requiredValue = var.kubernetes_mcp_identity.exchange_client_id },
        { expression = "size(claims.aud) == 1" },
      ]
      claimMappings = {
        username = { claim = "sub", prefix = "zitadel:" }
        groups = {
          expression = "['kubernetes_viewer', 'kubernetes_operator'].filter(r, r in ${local.mcp_roles} && '${var.kubernetes_mcp_identity.org_id}' in ${local.mcp_roles}[r]).map(r, 'zitadel:' + r)"
        }
      }
      userValidationRules = [{ expression = "size(user.groups) > 0" }]
    }]
  }
  mcp_authentication_patch = var.kubernetes_mcp_identity == null ? [] : [yamlencode({
    machine = {
      files = [{
        path        = "/var/lib/kubernetes-mcp/authentication.yaml"
        permissions = 420
        op          = "create"
        content     = yamlencode(local.mcp_authentication)
      }]
    }
    cluster = {
      apiServer = {
        extraArgs = { authentication-config = "/etc/kubernetes-mcp/authentication.yaml" }
        extraVolumes = [{
          hostPath  = "/var/lib/kubernetes-mcp"
          mountPath = "/etc/kubernetes-mcp"
          readonly  = true
        }]
      }
    }
  })]
}
