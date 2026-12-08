terraform {
  cloud {
    hostname     = "app.eu.terraform.io"
    organization = "nabsku"

    workspaces {
      name = "homelab-foundation"
    }
  }
}
