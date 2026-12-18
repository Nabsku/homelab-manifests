terraform {
  required_version = ">= 1.13.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.13.0"
    }
    infisical = {
      source  = "infisical/infisical"
      version = "0.20.32"
    }
    scaleway = {
      source  = "scaleway/scaleway"
      version = "2.95.0"
    }
  }
}

moved {
  from = scaleway_object_bucket.state
  to   = scaleway_object_bucket.state["cloudflare"]
}

moved {
  from = scaleway_object_bucket_policy.state
  to   = scaleway_object_bucket_policy.state["cloudflare"]
}

# Separate buckets keep each policy below Scaleway's ten-statement limit.
resource "scaleway_object_bucket" "state" {
  for_each = local.roots
  name     = each.key == "cloudflare" ? "nb-tofu-state-par" : "nb-tofu-state-${each.key}-par"
  region   = "fr-par"

  versioning {
    enabled = true
  }

  lifecycle_rule {
    id      = "expire-superseded-state-and-locks"
    prefix  = "homelab-${each.key}/terraform.tfstate"
    enabled = true

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    expiration {
      expired_object_delete_marker = true
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  runners = {
    for root, app in scaleway_iam_application.runner : root => {
      principal = { SCW = "application_id:${app.id}" }
      bucket    = scaleway_object_bucket.state[root].name
      state     = "${scaleway_object_bucket.state[root].name}/homelab-${root}/terraform.tfstate"
    }
  }
}

resource "scaleway_object_bucket_policy" "state" {
  for_each = local.runners
  bucket   = each.value.bucket
  region   = scaleway_object_bucket.state[each.key].region
  policy = jsonencode({
    Version = "2023-04-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { SCW = "application_id:${scaleway_iam_application.bootstrap.id}" }
        Action    = ["s3:*"]
        Resource  = [each.value.bucket, "${each.value.bucket}/*"]
      },
      {
        Effect    = "Allow"
        Principal = each.value.principal
        Action    = ["s3:ListBucket"]
        Resource  = [each.value.bucket]
      },
      {
        Effect    = "Allow"
        Principal = each.value.principal
        Action    = ["s3:GetObject", "s3:PutObject"]
        Resource  = [each.value.state]
      },
      {
        Effect    = "Allow"
        Principal = each.value.principal
        Action    = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource  = ["${each.value.state}.tflock"]
      }
    ]
  })
}
