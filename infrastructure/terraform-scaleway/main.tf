terraform {
  required_version = ">= 1.13.0"

  required_providers {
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

resource "scaleway_object_bucket" "state" {
  name   = "nb-tofu-state-par"
  region = "fr-par"

  versioning {
    enabled = true
  }

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  bucket = scaleway_object_bucket.state.name
  state  = "${local.bucket}/homelab-cloudflare/terraform.tfstate"
  runner = { SCW = "application_id:${scaleway_iam_application.cloudflare.id}" }
}

resource "scaleway_object_bucket_policy" "state" {
  bucket = local.bucket
  region = scaleway_object_bucket.state.region
  policy = jsonencode({
    Version = "2023-04-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { SCW = "application_id:${scaleway_iam_application.bootstrap.id}" }
        Action    = ["s3:*"]
        Resource  = [local.bucket, "${local.bucket}/*"]
      },
      {
        Effect    = "Allow"
        Principal = local.runner
        Action    = ["s3:ListBucket"]
        Resource  = [local.bucket]
      },
      {
        Effect    = "Allow"
        Principal = local.runner
        Action    = ["s3:GetObject", "s3:PutObject"]
        Resource  = [local.state]
      },
      {
        Effect    = "Allow"
        Principal = local.runner
        Action    = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource  = ["${local.state}.tflock"]
      }
    ]
  })
}
