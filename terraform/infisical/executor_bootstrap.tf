variable "executor_bootstrap_start" {
  description = "Fixed UTC start of a 15-minute create-only grant. Null removes only this grant from the existing ZITADEL writer. Issue a single-use, short-lived Universal Auth client secret outside OpenTofu."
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

resource "infisical_project_identity_specific_privilege" "executor_bootstrap" {
  count = var.executor_bootstrap_start == null ? 0 : 1

  project_slug                = local.homelab_slug
  identity_id                 = module.organization.identity_ids["zitadel_writer"]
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
