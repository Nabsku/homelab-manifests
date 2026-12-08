provider "unifi" {
  api_url = "https://192.168.4.1"
  site    = var.unifi_site
  # This private controller uses a local certificate that is not in the macOS
  # trust store. Keep the private-homelab TLS exception explicit and local.
  allow_insecure = true
}

provider "unifi-legacy" {
  api_url        = "https://192.168.4.1"
  site           = var.unifi_site
  allow_insecure = true
}
