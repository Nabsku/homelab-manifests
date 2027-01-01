variable "project_id" {
  type = string
}

resource "scaleway_iam_application" "bootstrap" {
  name = "tofu-state-bootstrap"
}

locals {
  roots = toset(["cloudflare", "foundation", "home-assistant", "infisical", "proxmox-access", "unifi", "zitadel"])
}

moved {
  from = scaleway_iam_application.cloudflare
  to   = scaleway_iam_application.runner["cloudflare"]
}

moved {
  from = scaleway_iam_policy.cloudflare
  to   = scaleway_iam_policy.runner["cloudflare"]
}

moved {
  from = scaleway_iam_api_key.cloudflare
  to   = scaleway_iam_api_key.runner["cloudflare"]
}

resource "scaleway_iam_application" "runner" {
  for_each = local.roots
  name     = "tofu-state-${each.key}"
}

resource "scaleway_iam_policy" "runner" {
  for_each       = local.roots
  name           = scaleway_iam_application.runner[each.key].name
  application_id = scaleway_iam_application.runner[each.key].id

  rule {
    project_ids = [var.project_id]
    permission_set_names = [
      "ObjectStorageBucketsRead",
      "ObjectStorageObjectsRead",
      "ObjectStorageObjectsWrite",
      "ObjectStorageObjectsDelete",
    ]
  }

  # Restrict the bucket before granting project-level Object Storage access.
  depends_on = [scaleway_object_bucket_policy.state]
}

resource "scaleway_iam_api_key" "runner" {
  for_each           = local.roots
  application_id     = scaleway_iam_application.runner[each.key].id
  default_project_id = var.project_id
  description        = "OpenTofu state for ${each.key == "cloudflare" ? "cloudflare-hooks" : each.key}"

  # Scaleway assigns the organization expiry on creation. Rotate explicitly
  # with -replace rather than replacing the key on every refresh.
  lifecycle {
    ignore_changes = [expires_at]
  }

  depends_on = [scaleway_iam_policy.runner]
}
