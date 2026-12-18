variable "project_id" {
  type = string
}

resource "scaleway_iam_application" "bootstrap" {
  name = "tofu-state-bootstrap"
}

resource "scaleway_iam_application" "cloudflare" {
  name = "tofu-state-cloudflare"
}

resource "scaleway_iam_policy" "cloudflare" {
  name           = "tofu-state-cloudflare"
  application_id = scaleway_iam_application.cloudflare.id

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

resource "scaleway_iam_api_key" "cloudflare" {
  application_id     = scaleway_iam_application.cloudflare.id
  default_project_id = var.project_id
  description        = "OpenTofu state for cloudflare-hooks"

  # Scaleway assigns the organization expiry on creation. Rotate explicitly
  # with -replace rather than replacing the key on every refresh.
  lifecycle {
    ignore_changes = [expires_at]
  }

  depends_on = [scaleway_iam_policy.cloudflare]
}
