variable "universal_auth" {
  description = "Universal Auth access token lifetime in seconds, keyed by identity."
  type        = map(object({ ttl = number }))
  default     = {}
}

resource "infisical_identity_universal_auth" "this" {
  for_each = var.universal_auth

  identity_id          = local.identity_ids[each.key]
  access_token_ttl     = each.value.ttl
  access_token_max_ttl = each.value.ttl
}

variable "jwt_auth" {
  description = "JWT verification keyed by identity. TTLs are in seconds."
  type = map(object({
    public_keys = optional(list(string))
    jwks_url    = optional(string)
    issuer      = string
    subject     = string
    audiences   = list(string)
    claims      = optional(map(string))
    ttl         = number
  }))
  default = {}

  validation {
    condition     = alltrue([for auth in var.jwt_auth : (auth.public_keys == null) != (auth.jwks_url == null)])
    error_message = "Set either public_keys or jwks_url for each JWT identity."
  }
}

resource "infisical_identity_jwt_auth" "this" {
  for_each = var.jwt_auth

  identity_id          = local.identity_ids[each.key]
  configuration_type   = each.value.jwks_url == null ? "static" : "jwks"
  jwks_url             = each.value.jwks_url
  public_keys          = each.value.public_keys
  bound_issuer         = each.value.issuer
  bound_subject        = each.value.subject
  bound_audiences      = each.value.audiences
  bound_claims         = each.value.claims
  access_token_ttl     = each.value.ttl
  access_token_max_ttl = each.value.ttl
}

variable "oidc_auth" {
  description = "OIDC discovery and trust policy keyed by identity. TTLs are in seconds."
  type = map(object({
    issuer    = string
    subject   = string
    audiences = list(string)
    claims    = optional(map(string))
    ttl       = number
  }))
  default = {}
}

resource "infisical_identity_oidc_auth" "this" {
  for_each = var.oidc_auth

  identity_id          = local.identity_ids[each.key]
  oidc_discovery_url   = each.value.issuer
  bound_issuer         = each.value.issuer
  bound_subject        = each.value.subject
  bound_audiences      = each.value.audiences
  bound_claims         = each.value.claims
  access_token_ttl     = each.value.ttl
  access_token_max_ttl = each.value.ttl
}
