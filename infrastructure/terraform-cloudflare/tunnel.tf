variable "account_id" {
  type = string
}

variable "zone_id" {
  type = string
}

locals {
  hostname = "hooks.wahner.dev"
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "public" {
  account_id = var.account_id
  name       = "homelab-public"
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "public" {
  account_id = var.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.public.id
  config = {
    ingress = [
      {
        hostname = local.hostname
        path     = "^/hooks/github$"
        service  = "http://homelab-public.envoy-gateway-system.svc.cluster.local:80"
      },
      { service = "http_status:404" }
    ]
  }
}

resource "cloudflare_dns_record" "hooks" {
  zone_id = var.zone_id
  name    = local.hostname
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.public.id}.cfargotunnel.com"
  proxied = true
  ttl     = 1
}
