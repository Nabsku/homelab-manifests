output "oidc_clients" {
  description = "OIDC client credentials keyed by application. Imported clients have no readable secret."
  value = {
    for key, app in zitadel_application_oidc.this : key => {
      client_id     = app.client_id
      client_secret = app.client_secret
    }
  }
  sensitive = true
}

output "argocd_project_id" {
  description = "ZITADEL project ID used by Argo CD."
  value       = zitadel_project.this["platform"].id
}

output "argocd_admin_role_key" {
  description = "Project role key to map to Argo CD administration."
  value       = zitadel_project_role.this["argocd_admin"].role_key
}

output "owner_subject" {
  description = "ZITADEL subject of the owner account, the only human allowed to sign in to Radarr."
  value       = one(data.zitadel_human_users.owner.user_ids)
  sensitive   = true
}

output "terraform_machine_user_id" {
  description = "ID of the steady-state ZITADEL Terraform machine user."
  value       = zitadel_machine_user.terraform.id
}

output "terraform_machine_key" {
  description = "Generated JWT profile for the steady-state Terraform machine user."
  value       = zitadel_machine_key.terraform.key_details
  sensitive   = true
}
output "kubernetes_identity" {
  description = "Public identifiers for the Kubernetes JWT authenticator and MCP audience."
  value = {
    project_id         = zitadel_project.this["kubernetes"].id
    org_id             = zitadel_organization.homelab.id
    native_client_id   = nonsensitive(zitadel_application_oidc.kubectl.client_id)
    exchange_client_id = nonsensitive(zitadel_application_oidc.this["kube_exchange"].client_id)
    link_client_id     = nonsensitive(zitadel_application_oidc.this["kube_link"].client_id)
  }
}
