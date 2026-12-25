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

run "argocd_delegation" {
  command = plan

  override_resource {
    target = zitadel_action.argocd_groups_claim
    values = { id = "1234" }
  }

  override_resource {
    target = zitadel_action.argocd_access
    values = { id = "5678" }
  }

  assert {
    condition = (
      zitadel_application_oidc.argocd_mcp.auth_method_type == "OIDC_AUTH_METHOD_TYPE_NONE" &&
      zitadel_application_oidc.argocd_mcp.access_token_type == "OIDC_TOKEN_TYPE_JWT" &&
      !zitadel_application_oidc.argocd_mcp.id_token_userinfo_assertion &&
      one(zitadel_application_oidc.argocd_mcp.redirect_uris) == "https://executor.apps.homeops.wahner.dev/api/oauth/callback" &&
      contains(zitadel_application_oidc.argocd_mcp.grant_types, "OIDC_GRANT_TYPE_TOKEN_EXCHANGE") &&
      !contains(zitadel_application_oidc.this["argocd"].grant_types, "OIDC_GRANT_TYPE_TOKEN_EXCHANGE")
    )
    error_message = "Use a separate public JWT exchange client with the Executor callback."
  }

  assert {
    condition = (
      one(zitadel_trigger_actions.argocd_groups_pre_userinfo.action_ids) == "1234" &&
      zitadel_trigger_actions.argocd_groups_pre_access_token.action_ids == toset(["1234", "5678"]) &&
      !zitadel_action.argocd_access.allowed_to_fail
    )
    error_message = "Keep the scope marker off ID tokens."
  }
}
