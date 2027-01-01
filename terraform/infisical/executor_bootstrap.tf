variable "executor_bootstrap_start" {
  description = "Fixed UTC start of a 15-minute create-only grant. Null removes the identity. Issue a single-use, short-lived Universal Auth client secret outside OpenTofu."
  type        = string
  default     = null

  validation {
    condition = var.executor_bootstrap_start == null || (
      can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$", var.executor_bootstrap_start)) &&
      can(timeadd(var.executor_bootstrap_start, "15m"))
    )
    error_message = "Provide a UTC timestamp in YYYY-MM-DDTHH:MM:SSZ format."
  }
}

resource "infisical_project_scoped_identity" "executor_bootstrap" {
  count = var.executor_bootstrap_start == null ? 0 : 1

  project_id            = var.project_id
  name                  = "homelab-executor-bootstrap"
  roles                 = [{ role_slug = "no-access" }]
  has_delete_protection = false
}

resource "infisical_identity_universal_auth" "executor_bootstrap" {
  count = length(infisical_project_scoped_identity.executor_bootstrap)

  identity_id          = infisical_project_scoped_identity.executor_bootstrap[count.index].id
  access_token_ttl     = 300
  access_token_max_ttl = 300
}

resource "infisical_project_identity_specific_privilege" "executor_bootstrap" {
  count = length(infisical_project_scoped_identity.executor_bootstrap)

  project_slug                = local.homelab_slug
  identity_id                 = infisical_project_scoped_identity.executor_bootstrap[count.index].id
  slug                        = "executor-bootstrap"
  is_temporary                = true
  temporary_mode              = "relative"
  temporary_range             = "15m"
  temporary_access_start_time = var.executor_bootstrap_start
  permissions_v2 = [{
    action  = ["create"]
    subject = "secrets"
    conditions = jsonencode({
      environment = { "$eq" = "prod" }
      secretPath  = { "$eq" = "/kubernetes/Executor" }
      secretName  = { "$in" = ["EXECUTOR_ORGANIZATION", "EXECUTOR_ACCESS_TOKEN"] }
    })
  }]
}
