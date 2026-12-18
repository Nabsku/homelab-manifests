provider "infisical" {}

variable "infisical_project_id" {
  type = string
}

locals {
  burrito_keys = {
    for root in setsubtract(local.roots, ["infisical"]) : root => "TOFU_STATE_${upper(replace(root, "-", "_"))}_SCW"
  }
}

moved {
  from = infisical_secret.cloudflare["ACCESS_KEY_ID"]
  to   = infisical_secret.access_key["cloudflare"]
}

moved {
  from = infisical_secret.cloudflare["SECRET_ACCESS_KEY"]
  to   = infisical_secret.secret_key["cloudflare"]
}

resource "infisical_secret" "access_key" {
  for_each = local.burrito_keys

  workspace_id     = var.infisical_project_id
  env_slug         = "prod"
  folder_path      = "/kubernetes/Burrito"
  name             = "${each.value}_ACCESS_KEY_ID"
  value_wo         = sensitive(scaleway_iam_api_key.runner[each.key].access_key)
  value_wo_version = 1

  lifecycle {
    replace_triggered_by = [scaleway_iam_api_key.runner[each.key]]
  }
}

resource "infisical_secret" "secret_key" {
  for_each = local.burrito_keys

  workspace_id     = var.infisical_project_id
  env_slug         = "prod"
  folder_path      = "/kubernetes/Burrito"
  name             = "${each.value}_SECRET_ACCESS_KEY"
  value_wo         = scaleway_iam_api_key.runner[each.key].secret_key
  value_wo_version = 1

  lifecycle {
    replace_triggered_by = [scaleway_iam_api_key.runner[each.key]]
  }
}
