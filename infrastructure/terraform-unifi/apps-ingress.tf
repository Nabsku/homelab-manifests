# Shared private application ingress DNS.
# The Envoy Gateway manifest reserves the same address so this wildcard does
# not follow a dynamically allocated load-balancer address.

resource "unifi_dns_record" "apps_homeops_wahner_dev" {
  provider    = unifi
  enabled     = true
  name        = "*.apps.homeops.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = "10.10.10.129"
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}

# The wildcard returns NXDOMAIN for AAAA queries, which breaks Wanderer's
# dual-stack lookup. An exact A record keeps the existing private TLS route.
resource "unifi_dns_record" "wanderer_pocketbase_apps_homeops_wahner_dev" {
  provider    = unifi
  enabled     = true
  name        = "wanderer-pb.apps.homeops.wahner.dev"
  port        = null
  priority    = null
  record_type = "A"
  site        = "default"
  ttl         = null
  value       = unifi_dns_record.apps_homeops_wahner_dev.value
  weight      = null

  lifecycle {
    prevent_destroy = true
  }
}
