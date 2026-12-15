mock_provider "infisical" {}

run "organization" {
  command = plan
  module {
    source = "./modules/organization"
  }

  variables {
    sso_settings = {
      enforce_sso              = true
      enforce_google_sso       = false
      admin_sso_bypass_enabled = true
      sso_mfa_trust            = "none"
    }
    projects = {
      existing = { id = "existing-project", slug = "prod" }
      new      = { slug = "new", manage = { name = "New project" } }
    }
    roles = {
      auditor = { project = null, name = "Auditor", slug = "auditor", permissions = [{ subject = "identity", action = ["read"] }] }
      viewer  = { project = "new", name = "Viewer", slug = "viewer", permissions = [{ subject = "secrets", action = ["describeSecret"] }] }
    }
    environments = {
      dev = { project = "new", name = "Development", slug = "dev" }
    }
    folders = {
      service = { project = "new", environment = "dev", name = "service", path = "/" }
    }
    identities = {
      ci  = { organization_id = "organization", name = "ci", role = "auditor" }
      app = { project = "existing", name = "app" }
    }
    memberships = {
      ci = { project = "new", identity = "ci", roles = ["viewer"] }
    }
    universal_auth = {
      app = { ttl = 600 }
    }
    oidc_auth = {
      ci = {
        issuer    = "https://issuer.example"
        subject   = "service:ci"
        audiences = ["infisical"]
        claims    = { ref = "refs/heads/main" }
        ttl       = 600
      }
    }
    grants = {
      app = {
        project     = "existing"
        identity    = "app"
        slug        = "read-dev"
        permissions = [{ subject = "secrets", action = ["describeSecret"], conditions = jsonencode({ environment = { "$eq" = "dev" } }) }]
      }
    }
  }

  assert {
    condition = (
      infisical_identity_universal_auth.this["app"].access_token_ttl == 600 &&
      infisical_identity_universal_auth.this["app"].access_token_max_ttl == 600
    )
    error_message = "Renewal must not extend the configured Universal Auth token lifetime."
  }

  assert {
    condition     = infisical_sso_settings.this[0].enforce_sso && infisical_sso_settings.this[0].admin_sso_bypass_enabled
    error_message = "Keep the explicit organization sign-in settings."
  }

  assert {
    condition     = keys(infisical_project.managed) == ["new"] && !infisical_project.managed["new"].should_create_default_envs
    error_message = "Existing project references must not create projects or default environments."
  }

  assert {
    condition     = infisical_project_scoped_identity.this["app"].project_id == "existing-project" && infisical_project_scoped_identity.this["app"].roles[0].role_slug == "no-access"
    error_message = "Project identity must stay in the selected project with no implicit permissions."
  }

  assert {
    condition     = infisical_project_identity_specific_privilege.this["app"].project_slug == "prod" && infisical_identity_oidc_auth.this["ci"].bound_claims["ref"] == "refs/heads/main"
    error_message = "Keep the project grant and OIDC restrictions."
  }

  assert {
    condition     = infisical_identity.this["ci"].role == infisical_org_role.this["auditor"].slug && infisical_project_identity.this["ci"].roles[0].role_slug == infisical_project_role.this["viewer"].slug
    error_message = "Keep organization and project roles separate."
  }

  assert {
    condition     = infisical_project_environment.this["dev"].slug == infisical_secret_folder.this["service"].environment_slug && !infisical_secret_folder.this["service"].force_delete
    error_message = "Folders must target the selected environment without recursive deletion."
  }
}

run "reject_ambiguous_identity_scope" {
  command = plan
  module {
    source = "./modules/organization"
  }

  variables {
    identities = { bad = { name = "bad", project = "one", organization_id = "org" } }
  }

  expect_failures = [var.identities]
}

run "reject_cross_project_grant" {
  command = plan
  module {
    source = "./modules/organization"
  }

  variables {
    projects = {
      one = { id = "1", slug = "one" }
      two = { id = "2", slug = "two" }
    }
    identities = { app = { name = "app", project = "one" } }
    grants = {
      bad = {
        project     = "two"
        identity    = "app"
        slug        = "cross-project"
        permissions = [{ subject = "secrets", action = ["describeSecret"] }]
      }
    }
  }

  expect_failures = [infisical_project_identity_specific_privilege.this["bad"]]
}
