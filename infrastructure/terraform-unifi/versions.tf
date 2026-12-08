terraform {
  required_providers {
    unifi = {
      source  = "ubiquiti-community/unifi"
      version = "0.70.1"
    }
    unifi-legacy = {
      source  = "filipowm/unifi"
      version = "1.1.0"
    }
  }
}
