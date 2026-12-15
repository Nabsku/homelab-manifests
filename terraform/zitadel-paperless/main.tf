locals {
  paperless_url = "https://paperless.apps.homeops.wahner.dev"
}

data "zitadel_human_users" "argocd_admin" {
  org_id            = var.zitadel_org_id
  login_name        = var.zitadel_argocd_admin_login_name
  login_name_method = "TEXT_QUERY_METHOD_EQUALS"
}

resource "zitadel_project" "paperless" {
  name                   = "Paperless-ngx"
  org_id                 = var.zitadel_org_id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "paperless_user" {
  org_id       = var.zitadel_org_id
  project_id   = zitadel_project.paperless.id
  role_key     = "paperless_user"
  display_name = "Paperless user"

  lifecycle {
    prevent_destroy = true
  }
}

# Other household members receive this role individually in ZITADEL.
resource "zitadel_user_grant" "paperless_owner" {
  org_id     = var.zitadel_org_id
  project_id = zitadel_project.paperless.id
  role_keys  = [zitadel_project_role.paperless_user.role_key]
  user_id    = one(data.zitadel_human_users.argocd_admin.user_ids)
}

resource "zitadel_application_oidc" "paperless" {
  name                        = "Paperless-ngx"
  org_id                      = var.zitadel_org_id
  project_id                  = zitadel_project.paperless.id
  redirect_uris               = ["${local.paperless_url}/accounts/oidc/zitadel/login/callback/"]
  post_logout_redirect_uris   = [local.paperless_url]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}
