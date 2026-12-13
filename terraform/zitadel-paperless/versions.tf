terraform {
  required_version = ">= 1.13.0"

  required_providers {
    zitadel = {
      source  = "zitadel/zitadel"
      version = "3.8.8"
    }
  }
}
