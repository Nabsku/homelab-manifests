terraform {
  cloud {
    hostname     = "app.eu.terraform.io"
    organization = "nabsku"

    workspaces {
      # Keep this workspace on Local execution so Burrito remains the runner.
      name = "homelab-zitadel"
    }
  }
}
