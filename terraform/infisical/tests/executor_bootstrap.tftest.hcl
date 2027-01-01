mock_provider "infisical" {}

variables {
  project_id                 = "test-project"
  infisical_state_passphrase = "synthetic-test-only-passphrase"
}

run "executor_disabled_by_default" {
  command = plan

  assert {
    condition = (
      length(infisical_project_scoped_identity.executor_bootstrap) == 0 &&
      length(infisical_identity_universal_auth.executor_bootstrap) == 0 &&
      length(infisical_project_identity_specific_privilege.executor_bootstrap) == 0
    )
    error_message = "Normal plans must not provision an Executor writer."
  }
}

run "executor_create_only" {
  command = plan

  variables {
    executor_bootstrap_start = "2030-01-02T03:04:05Z"
  }

  assert {
    condition = (
      infisical_project_scoped_identity.executor_bootstrap[0].project_id == "test-project" &&
      one(infisical_project_scoped_identity.executor_bootstrap[0].roles).role_slug == "no-access" &&
      !infisical_project_scoped_identity.executor_bootstrap[0].has_delete_protection &&
      infisical_identity_universal_auth.executor_bootstrap[0].access_token_ttl == 300 &&
      infisical_identity_universal_auth.executor_bootstrap[0].access_token_max_ttl == 300
    )
    error_message = "The disposable identity must have no base privileges and a five-minute token ceiling."
  }

  assert {
    condition = alltrue([for grant in infisical_project_identity_specific_privilege.executor_bootstrap : (
      grant.project_slug == "homelab-x-im5" && grant.is_temporary && grant.temporary_mode == "relative" &&
      grant.temporary_access_start_time == "2030-01-02T03:04:05Z" && grant.temporary_range == "15m" &&
      one(grant.permissions_v2).subject == "secrets" && one(grant.permissions_v2).action == toset(["create"]) &&
      one(grant.permissions_v2).conditions == jsonencode({
        environment = { "$eq" = "prod" }
        secretPath  = { "$eq" = "/kubernetes/Executor" }
        secretName  = { "$in" = ["EXECUTOR_ORGANIZATION", "EXECUTOR_ACCESS_TOKEN"] }
      })
    )]) && length(infisical_project_identity_specific_privilege.executor_bootstrap) == 1
    error_message = "Allow only the two Executor creates during the requested fixed window."
  }
}
