variable "account_id" {
  type = string
}

variable "zone_id" {
  type = string
}

locals {
  tunnel_id = "ba1c93c7-c2e1-4bbf-974e-99de36f09a1e"
  hostname  = "hooks.wahner.dev"
}

import {
  to = cloudflare_zero_trust_tunnel_cloudflared.public
  id = "${var.account_id}/${local.tunnel_id}"
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "public" {
  account_id = var.account_id
  name       = "homelab-public"
  config_src = "cloudflare"
}

import {
  to = cloudflare_zero_trust_tunnel_cloudflared_config.public
  id = "${var.account_id}/${local.tunnel_id}"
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

variable "hooks_record_id" {
  type = string
}

import {
  to = cloudflare_dns_record.hooks
  id = "${var.zone_id}/${var.hooks_record_id}"
}

resource "cloudflare_dns_record" "hooks" {
  zone_id = var.zone_id
  name    = local.hostname
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.public.id}.cfargotunnel.com"
  proxied = true
  ttl     = 1
}
