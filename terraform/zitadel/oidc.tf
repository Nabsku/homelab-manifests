locals {
  apps_domain = "apps.homeops.wahner.dev"

  # Every project requires a role grant before ZITADEL issues tokens.
  projects = {
    platform   = "Homelab platform"
    monitoring = "Monitoring API"
    jellyfin   = "Jellyfin"
    jellystat  = "Jellystat"
    digarr     = "Digarr"
    executor   = "Executor"
    kubernetes = "Kubernetes"
    paperless  = "Paperless-ngx"
  }

  roles = {
    argocd_admin        = { project = "platform", key = "admin", name = "Argo CD administrator" }
    grafana_admin       = { project = "platform", key = "grafana_admin", name = "Grafana administrator" }
    grafana_viewer      = { project = "platform", key = "grafana_viewer", name = "Grafana viewer" }
    vaultsmith_operator = { project = "platform", key = "vaultsmith_operator", name = "Vaultsmith operator" }
    wanderer_user       = { project = "platform", key = "wanderer_user", name = "Wanderer user" }
    burrito_operator    = { project = "platform", key = "burrito_operator", name = "Burrito operator" }
    prometheus_operator = { project = "platform", key = "prometheus_operator", name = "Prometheus operator" }
    jellyfin_user       = { project = "jellyfin", key = "jellyfin_user", name = "Jellyfin user" }
    jellystat_owner     = { project = "jellystat", key = "jellystat_owner", name = "Jellystat owner" }
    digarr_owner        = { project = "digarr", key = "digarr_owner", name = "Digarr owner" }
    executor_owner      = { project = "executor", key = "executor_owner", name = "Executor owner" }
    kubernetes_admin    = { project = "kubernetes", key = "kubernetes_admin", name = "Kubernetes administrator" }
    kubernetes_viewer   = { project = "kubernetes", key = "kubernetes_viewer", name = "Kubernetes viewer" }
    kubernetes_operator = { project = "kubernetes", key = "kubernetes_operator", name = "Kubernetes operator" }
    paperless_user      = { project = "paperless", key = "paperless_user", name = "Paperless user" }
  }

  # The owner holds one grant per project. ZITADEL replaces a grant's complete
  # role set when it changes. Other household members are granted in ZITADEL.
  owner_grants = {
    platform   = ["argocd_admin", "grafana_admin", "vaultsmith_operator", "wanderer_user", "burrito_operator", "prometheus_operator"]
    jellyfin   = ["jellyfin_user"]
    jellystat  = ["jellystat_owner"]
    digarr     = ["digarr_owner"]
    executor   = ["executor_owner"]
    kubernetes = ["kubernetes_admin", "kubernetes_operator"]
    paperless  = ["paperless_user"]
  }

  # Attributes left null keep the provider default.
  oidc_app_defaults = {
    project                     = "platform"
    redirect_paths              = null
    post_logout_redirect_uris   = null
    refresh_tokens              = false
    access_token_type           = "OIDC_TOKEN_TYPE_BEARER"
    auth_method_type            = "OIDC_AUTH_METHOD_TYPE_BASIC"
    role_assertion              = null
    id_token_userinfo_assertion = true
  }

  oidc_apps = { for key, app in {
    kube_link      = { name = "Executor Kubernetes", project = "kubernetes", host = "executor", redirect_paths = ["/api/oauth/callback"], post_logout_redirect_uris = [], refresh_tokens = true, role_assertion = true, access_token_type = "OIDC_TOKEN_TYPE_JWT" }
    kube_exchange  = { name = "Kubernetes MCP exchange", project = "kubernetes", host = "unused", redirect_paths = [], post_logout_redirect_uris = [], role_assertion = true, access_token_type = "OIDC_TOKEN_TYPE_JWT" }
    argocd         = { name = "Argo CD", host = "argocd", redirect_paths = ["/auth/callback"], role_assertion = true }
    grafana        = { name = "Grafana", host = "grafana", redirect_paths = ["/login/generic_oauth"], role_assertion = true, refresh_tokens = true, access_token_type = "OIDC_TOKEN_TYPE_JWT" }
    vaultsmith     = { name = "Vaultsmith", host = "vaultsmith", redirect_paths = ["/auth/callback"], role_assertion = true, refresh_tokens = true }
    wanderer       = { name = "Wanderer", host = "wanderer", redirect_paths = ["/login/redirect"], role_assertion = true }
    burrito        = { name = "Burrito", host = "burrito", redirect_paths = ["/auth/callback"], role_assertion = true }
    homepage       = { name = "Homepage", host = "homepage", redirect_paths = ["/api/auth/callback/homepage-oidc"] }
    prometheus     = { name = "Prometheus", host = "prometheus", redirect_paths = ["/oauth2/callback"] }
    protect_stream = { name = "Protect stream", host = "protect-stream", redirect_paths = ["/oauth2/callback"] }
    digarr         = { name = "Digarr", host = "digarr", project = "digarr", redirect_paths = ["/oauth2/callback"] }
    executor       = { name = "Executor", host = "executor", project = "executor", redirect_paths = ["/api/auth/callback/sso"], auth_method_type = "OIDC_AUTH_METHOD_TYPE_POST" }
    jellyfin       = { name = "Jellyfin", host = "jellyfin", project = "jellyfin", redirect_paths = ["/sso/OID/redirect/zitadel"], post_logout_redirect_uris = [] }
    jellystat      = { name = "Jellystat", host = "jellystat", project = "jellystat", redirect_paths = ["/oauth2/callback"], post_logout_redirect_uris = [] }
    radarr         = { name = "Radarr", host = "radarr", redirect_paths = ["/signin-oidc"], post_logout_redirect_uris = ["/signout-callback-oidc"], auth_method_type = "OIDC_AUTH_METHOD_TYPE_POST", id_token_userinfo_assertion = null }
    paperless      = { name = "Paperless-ngx", host = "paperless", project = "paperless", redirect_paths = ["/accounts/oidc/zitadel/login/callback/"] }
  } : key => merge(local.oidc_app_defaults, app, { url = "https://${app.host}.${local.apps_domain}" }) }
}

resource "zitadel_project" "this" {
  for_each = local.projects

  name                   = each.value
  org_id                 = zitadel_organization.homelab.id
  project_role_assertion = true
  project_role_check     = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_role" "this" {
  for_each = local.roles

  org_id       = zitadel_organization.homelab.id
  project_id   = zitadel_project.this[each.value.project].id
  role_key     = each.value.key
  display_name = each.value.name

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_user_grant" "owner" {
  for_each = local.owner_grants

  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.this[each.key].id
  role_keys  = [for role in each.value : zitadel_project_role.this[role].role_key]
  user_id    = one(data.zitadel_human_users.owner.user_ids)
}

resource "zitadel_application_oidc" "this" {
  for_each = local.oidc_apps

  name                        = each.value.name
  org_id                      = zitadel_organization.homelab.id
  project_id                  = zitadel_project.this[each.value.project].id
  redirect_uris               = each.key == "kube_exchange" ? ["https://unused.invalid/callback"] : [for path in each.value.redirect_paths : "${each.value.url}${path}"]
  post_logout_redirect_uris   = each.value.post_logout_redirect_uris == null ? [each.value.url] : length(each.value.post_logout_redirect_uris) == 0 ? null : [for path in each.value.post_logout_redirect_uris : "${each.value.url}${path}"]
  response_types              = ["OIDC_RESPONSE_TYPE_CODE"]
  grant_types                 = concat(["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"], each.value.refresh_tokens ? ["OIDC_GRANT_TYPE_REFRESH_TOKEN"] : [], each.key == "kube_exchange" ? ["OIDC_GRANT_TYPE_TOKEN_EXCHANGE"] : [])
  app_type                    = "OIDC_APP_TYPE_WEB"
  auth_method_type            = each.value.auth_method_type
  version                     = "OIDC_VERSION_1_0"
  access_token_type           = each.value.access_token_type
  id_token_role_assertion     = each.value.role_assertion
  access_token_role_assertion = each.value.role_assertion
  id_token_userinfo_assertion = each.value.id_token_userinfo_assertion

  login_version {
    login_v2 {}
  }

  lifecycle {
    prevent_destroy = true
  }
}
