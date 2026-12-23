mock_provider "zitadel" {
  mock_data "zitadel_human_users" {
    defaults = { user_ids = ["123"] }
  }
}
mock_provider "infisical" {}

variables {
  zitadel_state_passphrase        = "synthetic-test-only-not-a-real-passphrase"
  zitadel_org_name                = "test"
  zitadel_argocd_admin_login_name = "owner@example.invalid"
  zitadel_jwt_profile_json        = "{}"
}

run "kubernetes_clients" {
  command = plan

  assert {
    condition = (
      zitadel_project.this["kubernetes"].project_role_check &&
      local.owner_grants.kubernetes == ["kubernetes_admin", "kubernetes_operator"] &&
      zitadel_application_oidc.kubectl.auth_method_type == "OIDC_AUTH_METHOD_TYPE_NONE" &&
      zitadel_application_oidc.kubectl.id_token_role_assertion &&
      !contains(zitadel_application_oidc.kubectl.grant_types, "OIDC_GRANT_TYPE_TOKEN_EXCHANGE") &&
      local.oidc_apps.kube_link.project == "kubernetes" &&
      local.oidc_apps.kube_exchange.project == "kubernetes" &&
      local.oidc_apps.executor.project == "executor"
    )
    error_message = "Kubernetes requires its own project and explicit grants."
  }

  assert {
    condition = (
      one(zitadel_application_oidc.this["kube_link"].redirect_uris) == "https://executor.apps.homeops.wahner.dev/api/oauth/callback" &&
      contains(zitadel_application_oidc.this["kube_link"].grant_types, "OIDC_GRANT_TYPE_REFRESH_TOKEN") &&
      !contains(zitadel_application_oidc.this["kube_exchange"].grant_types, "OIDC_GRANT_TYPE_REFRESH_TOKEN") &&
      one([for key, app in zitadel_application_oidc.this : key if contains(app.grant_types, "OIDC_GRANT_TYPE_TOKEN_EXCHANGE")]) == "kube_exchange" &&
      local.oidc_keys.KUBE_EXCHANGE_OIDC_CLIENT_SECRET.folder != local.oidc_keys.KUBE_LINK_OIDC_CLIENT_SECRET.folder
    )
    error_message = "Only the broker can exchange tokens; the broker cannot refresh them."
  }
}
