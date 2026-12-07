variable "zitadel_domain" {
  description = "Canonical ZITADEL hostname without a scheme."
  type        = string
  default     = "zitadel.apps.homeops.wahner.dev"
}

variable "zitadel_org_id" {
  description = "ID of the existing homelab organization to import."
  type        = string
}

variable "zitadel_org_name" {
  description = "Current name of the existing homelab organization."
  type        = string
}

variable "zitadel_argocd_admin_login_name" {
  description = "Login name of the human administrator who receives the Argo CD project role."
  type        = string
}

variable "zitadel_jwt_profile_json" {
  description = "JWT profile JSON for the temporary bootstrap or steady-state machine user."
  type        = string
  sensitive   = true
}
