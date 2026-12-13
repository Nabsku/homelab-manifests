variable "zitadel_org_id" {
  description = "ID of the existing homelab organization."
  type        = string
}

variable "zitadel_argocd_admin_login_name" {
  description = "Exact login name of the initial Paperless administrator."
  type        = string
}

variable "zitadel_jwt_profile_json" {
  description = "JWT profile JSON for the ZITADEL automation identity."
  type        = string
  sensitive   = true
}
