provider "github" {
  owner = "Nabsku"
}

# The Infisical root must be able to read its state without using Infisical.
resource "github_actions_environment_secret" "infisical" {
  for_each = toset(["ACCESS_KEY_ID", "SECRET_ACCESS_KEY"])

  repository  = "homelab-manifests"
  environment = "infisical"
  secret_name = "SCW_${each.key}"
  value       = each.key == "ACCESS_KEY_ID" ? scaleway_iam_api_key.runner["infisical"].access_key : scaleway_iam_api_key.runner["infisical"].secret_key
}
