locals {
  argocd_url     = "https://argocd.apps.homeops.wahner.dev"
  grafana_url    = "https://grafana.apps.homeops.wahner.dev"
  vaultsmith_url = "https://vaultsmith.apps.homeops.wahner.dev"
  wanderer_url   = "https://wanderer.apps.homeops.wahner.dev"
  burrito_url    = "https://burrito.apps.homeops.wahner.dev"
  homepage_url   = "https://homepage.apps.homeops.wahner.dev"
  prometheus_url = "https://prometheus.apps.homeops.wahner.dev"
  jellyfin_url   = "https://jellyfin.apps.homeops.wahner.dev"
  jellystat_url  = "https://jellystat.apps.homeops.wahner.dev"
  camera_url     = "https://protect-stream.apps.homeops.wahner.dev"
  digarr_url     = "https://digarr.apps.homeops.wahner.dev"
  paperless_url  = "https://paperless.apps.homeops.wahner.dev"
  radarr_url     = "https://radarr.apps.homeops.wahner.dev"

  argocd_groups_claim_script = <<-EOT
    function groupsClaim(ctx, api) {
      if (ctx.v1.user.grants === undefined || ctx.v1.user.grants.count == 0) {
        return;
      }

      let grants = [];
      ctx.v1.user.grants.grants.forEach((claim) => {
        claim.roles.forEach((role) => {
          grants.push(role);
        });
      });

      api.v1.claims.setClaim("groups", grants);
    }
  EOT
}

import {
  to = zitadel_organization.homelab
  id = var.zitadel_org_id
}

resource "zitadel_organization" "homelab" {
  name = var.zitadel_org_name

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project" "platform" {
  name                   = "Homelab platform"
  org_id                 = zitadel_organization.homelab.id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project" "jellyfin" {
  name                   = "Jellyfin"
  org_id                 = zitadel_organization.homelab.id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project" "jellystat" {
  name                   = "Jellystat"
  org_id                 = zitadel_organization.homelab.id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project" "digarr" {
  name                   = "Digarr"
  org_id                 = zitadel_organization.homelab.id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project" "paperless" {
  name                   = "Paperless-ngx"
  org_id                 = zitadel_organization.homelab.id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "argocd_admin" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "admin"
  display_name = "Argo CD administrator"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "grafana_admin" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "grafana_admin"
  display_name = "Grafana administrator"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "grafana_viewer" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "grafana_viewer"
  display_name = "Grafana viewer"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "vaultsmith_operator" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "vaultsmith_operator"
  display_name = "Vaultsmith operator"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "wanderer_user" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "wanderer_user"
  display_name = "Wanderer user"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "burrito_operator" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "burrito_operator"
  display_name = "Burrito operator"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "prometheus_operator" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.platform.id
  role_key     = "prometheus_operator"
  display_name = "Prometheus operator"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "jellyfin_user" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.jellyfin.id
  role_key     = "jellyfin_user"
  display_name = "Jellyfin user"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "jellystat_owner" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.jellystat.id
  role_key     = "jellystat_owner"
  display_name = "Jellystat owner"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "digarr_owner" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.digarr.id
  role_key     = "digarr_owner"
  display_name = "Digarr owner"

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "paperless_user" {
  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.paperless.id
  role_key     = "paperless_user"
  display_name = "Paperless user"

  lifecycle {
    prevent_destroy = true
  }
}

data "zitadel_human_users" "argocd_admin" {
  org_id            = zitadel_organization.homelab.id
  login_name        = var.zitadel_argocd_admin_login_name
  login_name_method = "TEXT_QUERY_METHOD_EQUALS"
}

resource "zitadel_user_grant" "argocd_admin" {
  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.platform.id
  # Keep one grant for this user and project; ZITADEL replaces the complete
  # role set when this resource changes.
  role_keys = [
    zitadel_project_role.argocd_admin.role_key,
    zitadel_project_role.grafana_admin.role_key,
    zitadel_project_role.vaultsmith_operator.role_key,
    zitadel_project_role.wanderer_user.role_key,
    zitadel_project_role.burrito_operator.role_key,
    zitadel_project_role.prometheus_operator.role_key,
  ]
  user_id = one(data.zitadel_human_users.argocd_admin.user_ids)
}

resource "zitadel_user_grant" "jellyfin_user" {
  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.jellyfin.id
  role_keys  = [zitadel_project_role.jellyfin_user.role_key]
  user_id    = one(data.zitadel_human_users.argocd_admin.user_ids)
}

resource "zitadel_user_grant" "jellystat_owner" {
  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.jellystat.id
  role_keys  = [zitadel_project_role.jellystat_owner.role_key]
  user_id    = one(data.zitadel_human_users.argocd_admin.user_ids)
}

resource "zitadel_user_grant" "digarr_owner" {
  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.digarr.id
  role_keys  = [zitadel_project_role.digarr_owner.role_key]
  user_id    = one(data.zitadel_human_users.argocd_admin.user_ids)
}

# Other household members receive this role individually in ZITADEL.
resource "zitadel_user_grant" "paperless_owner" {
  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.paperless.id
  role_keys  = [zitadel_project_role.paperless_user.role_key]
  user_id    = one(data.zitadel_human_users.argocd_admin.user_ids)
}

resource "zitadel_action" "argocd_groups_claim" {
  name            = "groupsClaim"
  org_id          = zitadel_organization.homelab.id
  script          = local.argocd_groups_claim_script
  timeout         = "10s"
  allowed_to_fail = true
}

resource "zitadel_trigger_actions" "argocd_groups_pre_userinfo" {
  action_ids   = [zitadel_action.argocd_groups_claim.id]
  flow_type    = "FLOW_TYPE_CUSTOMISE_TOKEN"
  org_id       = zitadel_organization.homelab.id
  trigger_type = "TRIGGER_TYPE_PRE_USERINFO_CREATION"
}

resource "zitadel_trigger_actions" "argocd_groups_pre_access_token" {
  action_ids   = [zitadel_action.argocd_groups_claim.id]
  flow_type    = "FLOW_TYPE_CUSTOMISE_TOKEN"
  org_id       = zitadel_organization.homelab.id
  trigger_type = "TRIGGER_TYPE_PRE_ACCESS_TOKEN_CREATION"
}

resource "zitadel_application_oidc" "argocd" {
  name                        = "Argo CD"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.platform.id
  redirect_uris               = ["${local.argocd_url}/auth/callback"]
  post_logout_redirect_uris   = [local.argocd_url]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_role_assertion     = true
  access_token_role_assertion = true
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_application_oidc" "grafana" {
  name                      = "Grafana"
  org_id                    = zitadel_organization.homelab.id
  project_id                = zitadel_project.platform.id
  redirect_uris             = ["${local.grafana_url}/login/generic_oauth"]
  post_logout_redirect_uris = [local.grafana_url]
  response_types            = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types = [
    "OIDC_GRANT_TYPE_AUTHORIZATION_CODE",
    "OIDC_GRANT_TYPE_REFRESH_TOKEN",
  ]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_role_assertion     = true
  access_token_role_assertion = true
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_application_oidc" "vaultsmith" {
  name                      = "Vaultsmith"
  org_id                    = zitadel_organization.homelab.id
  project_id                = zitadel_project.platform.id
  redirect_uris             = ["${local.vaultsmith_url}/auth/callback"]
  post_logout_redirect_uris = [local.vaultsmith_url]
  response_types            = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types = [
    "OIDC_GRANT_TYPE_AUTHORIZATION_CODE",
    "OIDC_GRANT_TYPE_REFRESH_TOKEN",
  ]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_role_assertion     = true
  access_token_role_assertion = true
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_application_oidc" "wanderer" {
  name                        = "Wanderer"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.platform.id
  redirect_uris               = ["${local.wanderer_url}/login/redirect"]
  post_logout_redirect_uris   = [local.wanderer_url]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_role_assertion     = true
  access_token_role_assertion = true
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_application_oidc" "burrito" {
  name                        = "Burrito"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.platform.id
  redirect_uris               = ["${local.burrito_url}/auth/callback"]
  post_logout_redirect_uris   = [local.burrito_url]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
  id_token_role_assertion     = true
  access_token_role_assertion = true
  id_token_userinfo_assertion = true

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_application_oidc" "homepage" {
  name                        = "Homepage"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.platform.id
  redirect_uris               = ["${local.homepage_url}/api/auth/callback/homepage-oidc"]
  post_logout_redirect_uris   = [local.homepage_url]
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

resource "zitadel_application_oidc" "prometheus" {
  name                        = "Prometheus"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.platform.id
  redirect_uris               = ["${local.prometheus_url}/oauth2/callback"]
  post_logout_redirect_uris   = [local.prometheus_url]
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

resource "zitadel_application_oidc" "protect_stream" {
  name                        = "Protect stream"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.platform.id
  redirect_uris               = ["${local.camera_url}/oauth2/callback"]
  post_logout_redirect_uris   = [local.camera_url]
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

resource "zitadel_application_oidc" "digarr" {
  name                        = "Digarr"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.digarr.id
  redirect_uris               = ["${local.digarr_url}/oauth2/callback"]
  post_logout_redirect_uris   = [local.digarr_url]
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

resource "zitadel_application_oidc" "jellyfin" {
  name                        = "Jellyfin"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.jellyfin.id
  redirect_uris               = ["${local.jellyfin_url}/sso/OID/redirect/zitadel"]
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

resource "zitadel_application_oidc" "paperless" {
  name                        = "Paperless-ngx"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.paperless.id
  redirect_uris               = ["${local.paperless_url}/oauth2/callback"]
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

resource "zitadel_application_oidc" "jellystat" {
  name                        = "Jellystat"
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.jellystat.id
  redirect_uris               = ["${local.jellystat_url}/oauth2/callback"]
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

resource "zitadel_application_oidc" "radarr" {
  name                      = "Radarr"
  org_id                    = zitadel_organization.homelab.id
  project_id                = zitadel_project.platform.id
  redirect_uris             = ["${local.radarr_url}/signin-oidc"]
  post_logout_redirect_uris = ["${local.radarr_url}/signout-callback-oidc"]
  response_types            = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types               = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"]
  app_type                  = "OIDC_APP_TYPE_WEB"
  auth_method_type          = "OIDC_AUTH_METHOD_TYPE_POST"
  version                   = "OIDC_VERSION_1_0"
  access_token_type         = "OIDC_TOKEN_TYPE_BEARER"

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_machine_user" "terraform" {
  name              = "Terraform automation"
  user_name         = "terraform-automation"
  description       = "Manual Burrito runner for the homelab ZITADEL layer."
  org_id            = zitadel_organization.homelab.id
  access_token_type = "ACCESS_TOKEN_TYPE_JWT"
  with_secret       = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_org_member" "terraform" {
  org_id  = zitadel_organization.homelab.id
  user_id = zitadel_machine_user.terraform.id
  roles   = ["ORG_OWNER"]

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_machine_key" "terraform" {
  org_id   = zitadel_organization.homelab.id
  user_id  = zitadel_machine_user.terraform.id
  key_type = "KEY_TYPE_JSON"
}
