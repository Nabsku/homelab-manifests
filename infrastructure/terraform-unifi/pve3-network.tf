# New pve3 network objects managed after the original UniFi adoption.

resource "unifi_client" "pve3" {
  allow_existing         = true
  blocked                = false
  fixed_ip               = "192.168.4.23"
  local_dns_record       = "pve3"
  mac                    = "c8:ff:bf:0f:58:8c"
  name                   = "pve3"
  site                   = "default"
  skip_forget_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_dns_record" "pve3" {
  provider    = unifi
  enabled     = true
  name        = "pve3.homeops.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "192.168.4.23"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}
