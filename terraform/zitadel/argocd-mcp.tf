resource "zitadel_application_oidc" "argocd_mcp" {
  name                        = "Argo CD MCP"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.this["platform"].id
  redirect_uris               = ["https://executor.${local.apps_domain}/api/oauth/callback"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN", "OIDC_GRANT_TYPE_TOKEN_EXCHANGE"]
  app_type                    = "OIDC_APP_TYPE_USER_AGENT"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_NONE"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_JWT"
  access_token_role_assertion = true
  id_token_role_assertion     = false
  id_token_userinfo_assertion = false

  login_version {
    login_v2 {}
  }
}

resource "zitadel_action" "argocd_access" {
  name            = "argoAccess"
  org_id          = zitadel_organization.homelab.id
  timeout         = "10s"
  allowed_to_fail = false
  script          = <<-EOT
    function argoAccess(ctx, api) {
      if (ctx.v1.application.getClientId() !== "${nonsensitive(zitadel_application_oidc.argocd_mcp.client_id)}") return;
      api.v1.claims.setClaim("scope", "openid");
      const grants = ctx.v1.user.grants;
      if (!grants || !grants.grants) return;
      const authorized = grants.grants.some(grant =>
        grant.projectId === "${zitadel_project.this["platform"].id}" &&
        grant.userGrantResourceOwner === "${zitadel_organization.homelab.id}" &&
        grant.roles.indexOf("admin") !== -1
      );
      if (authorized) api.v1.claims.setClaim("argocd_groups", ["delegated:argocd-operators"]);
    }
  EOT
}

output "argocd_mcp_audiences" {
  value = {
    mcp    = nonsensitive(zitadel_application_oidc.argocd_mcp.client_id)
    argocd = nonsensitive(zitadel_application_oidc.this["argocd"].client_id)
  }
}
