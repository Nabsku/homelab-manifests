terraform {
  required_version = ">= 1.13.0"

  required_providers {
    infisical = {
      source  = "infisical/infisical"
      version = "0.20.32"
    }
    zitadel = {
      source  = "zitadel/zitadel"
      version = "3.8.8"
    }
  }
}
