provider "infisical" {}

variable "infisical_project_id" {
  type = string
}

resource "infisical_secret" "cloudflare" {
  for_each = toset(["ACCESS_KEY_ID", "SECRET_ACCESS_KEY"])

  workspace_id = var.infisical_project_id
  env_slug     = "prod"
  folder_path  = "/kubernetes/Burrito"
  name         = "TOFU_STATE_CLOUDFLARE_SCW_${each.key}"
  value_wo     = each.key == "ACCESS_KEY_ID" ? scaleway_iam_api_key.cloudflare.access_key : scaleway_iam_api_key.cloudflare.secret_key

  # Republish both fields whenever the key is replaced.
  value_wo_version = 1

  lifecycle {
    replace_triggered_by = [scaleway_iam_api_key.cloudflare]
  }
}
