resource "zitadel_application_oidc" "kubectl" {
  name                        = "Kubernetes CLI"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.this["kubernetes"].id
  redirect_uris               = ["http://localhost:8000", "http://localhost:18000"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
  app_type                    = "OIDC_APP_TYPE_NATIVE"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_NONE"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_role_assertion     = true
  id_token_userinfo_assertion = false

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}
