variable "sso_settings" {
  description = "Opt in to managing sign-in policy for the authenticated root organization. Destroying the resource resets the policy to Infisical defaults."
  type = object({
    enforce_sso              = bool
    enforce_google_sso       = bool
    admin_sso_bypass_enabled = bool
    sso_mfa_trust            = string
  })
  default = null
}

resource "infisical_sso_settings" "this" {
  count = var.sso_settings == null ? 0 : 1

  enforce_sso              = var.sso_settings.enforce_sso
  enforce_google_sso       = var.sso_settings.enforce_google_sso
  admin_sso_bypass_enabled = var.sso_settings.admin_sso_bypass_enabled
  sso_mfa_trust            = var.sso_settings.sso_mfa_trust
}
