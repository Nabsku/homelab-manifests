variable "account_id" {
  type = string
}

locals {
  tunnel_id = "ba1c93c7-c2e1-4bbf-974e-99de36f09a1e"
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
    ingress = [{ service = "http_status:404" }]
  }
}
