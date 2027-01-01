terraform {
  required_version = ">= 1.13.0"

  required_providers {
    unifi = {
      source  = "ubiquiti-community/unifi"
      version = "0.70.2"
    }
    unifi-legacy = {
      source  = "filipowm/unifi"
      version = "1.1.0"
    }
  }
}
