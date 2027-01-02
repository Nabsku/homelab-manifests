mock_provider "infisical" {}

variables {
  project_id                 = "test-project"
  infisical_state_passphrase = "synthetic-test-only-passphrase"
}

run "executor_create_only" {
  command = plan

  assert {
    condition = keys(local.grants) == ["eso", "executor_push", "zitadel_writer"] && local.grants.eso.identity == "eso" && local.grants.eso.permissions == [{
      action  = ["describeSecret", "readValue"]
      subject = "secrets"
      conditions = jsonencode({
        environment = { "$eq" = "prod" }
        secretPath  = { "$glob" = "/kubernetes/**" }
      })
    }] && local.grants.zitadel_writer.permissions == local.oidc_permissions
    error_message = "Preserve the shared ESO read scope and keep the ZITADEL writer limited to OIDC."
  }

  assert {
    condition = local.grants.executor_push == {
      project  = "homelab"
      identity = "eso"
      slug     = "executor-push"
      permissions = [{
        action  = ["create"]
        subject = "secrets"
        conditions = jsonencode({
          environment = { "$eq" = "prod" }
          secretPath  = { "$eq" = "/kubernetes/Executor" }
          secretName  = { "$in" = ["EXECUTOR_ORGANIZATION", "EXECUTOR_ACCESS_TOKEN"] }
        })
      }]
    }
    error_message = "Only ESO may create the two Executor keys in the production Executor folder."
  }
}
