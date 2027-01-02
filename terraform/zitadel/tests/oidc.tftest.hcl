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

run "platform_membership" {
  command = plan

  override_resource {
    target = zitadel_project.this["platform"]
    values = { id = "456" }
  }

  override_resource {
    target = zitadel_machine_user.terraform
    values = { id = "789" }
  }

  assert {
    condition = (
      zitadel_project_member.terraform_platform.project_id == "456" &&
      zitadel_project_member.terraform_platform.user_id == "789" &&
      zitadel_project_member.terraform_platform.roles == toset(["PROJECT_OWNER"])
    )
    error_message = "Only the automation user needs project ownership on Homelab platform."
  }
}

run "only_configured_clients_publish_credentials" {
  command = plan

  assert {
    condition = toset(keys(infisical_secret.oidc)) == toset(flatten([
      for app in keys(local.oidc_apps) : concat(
        ["${upper(app)}_OIDC_CLIENT_ID"],
        app == "paperless" ? [] : ["${upper(app)}_OIDC_CLIENT_SECRET"]
      ) if contains(keys(local.oidc_folders), app)
    ]))
    error_message = "An access mapping must not keep retired credentials alive."
  }
}
