mock_provider "infisical" {}

variables {
  project_id                 = "test-project"
  infisical_state_passphrase = "synthetic-test-only-passphrase"
}

run "oidc_writer_scope" {
  command = plan

  assert {
    condition = toset(flatten([
      for rule in local.oidc_permissions : [
        for name in jsondecode(rule.conditions).secretName["$in"] :
        "${rule.subject}:${jsondecode(rule.conditions).environment["$eq"]}:${jsondecode(rule.conditions).secretPath["$eq"]}:${name}"
      ] if contains(rule.action, "delete")
      ])) == toset(flatten([
      for app, folder in jsondecode(file("${path.module}/../zitadel/oidc-folders.json")) : [
        for suffix in(app == "paperless" ? ["ID"] : ["ID", "SECRET"]) :
        "secrets:prod:/kubernetes/${folder}:${upper(app)}_OIDC_CLIENT_${suffix}"
      ]
    ]))
    error_message = "Only the exact managed OIDC keys in their mapped production folders may be deleted."
  }
}
