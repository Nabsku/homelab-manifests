provider "infisical" {}

locals {
  infisical_project_id = "28c68ea0-5c43-431b-8bc1-1c54ff0905f9"
  oidc_folders         = jsondecode(file("${path.module}/oidc-folders.json"))

  # Paperless was imported, so ZITADEL cannot return its secret.
  oidc_keys = merge([for app, folder in local.oidc_folders : {
    for field in(app == "paperless" ? ["client_id"] : ["client_id", "client_secret"]) :
    "${upper(app)}_OIDC_${upper(field)}" => {
      app    = app
      field  = field
      folder = "/kubernetes/${folder}"
    }
  } if app != "prometheus"]...)
}

# Grafana and vmauth must agree on the same API audience.
resource "infisical_secret" "monitoring_project_id" {
  workspace_id     = local.infisical_project_id
  env_slug         = "prod"
  folder_path      = "/kubernetes/${local.oidc_folders.grafana}"
  name             = "GRAFANA_MONITORING_PROJECT_ID"
  value_wo         = zitadel_project.this["monitoring"].id
  value_wo_version = 1

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [secret_reminder]
  }
}

resource "infisical_secret" "oidc" {
  for_each = local.oidc_keys

  workspace_id = local.infisical_project_id
  env_slug     = "prod"
  folder_path  = each.value.folder
  name         = each.key
  # OpenTofu treats a sensitivity mark on an imported write-only field as an
  # update. Strip it only at the provider boundary; value_wo never enters state.
  value_wo = nonsensitive(zitadel_application_oidc.this[each.value.app][each.value.field])
  # Write-only imports start at 1. Increment the affected key on rotation.
  value_wo_version = 1

  lifecycle {
    prevent_destroy = true
    # Infisical owns reminders. The provider imports an unset reminder as zero days.
    ignore_changes = [secret_reminder]

    precondition {
      condition     = try(length(zitadel_application_oidc.this[each.value.app][each.value.field]) > 0, false)
      error_message = "Cannot publish an unavailable ZITADEL credential for ${each.key}."
    }
  }
}
