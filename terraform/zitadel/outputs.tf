output "argocd_project_id" {
  description = "ZITADEL project ID used by Argo CD."
  value       = zitadel_project.platform.id
}

output "argocd_client_id" {
  description = "OIDC client ID for Argo CD."
  value       = zitadel_application_oidc.argocd.client_id
  sensitive   = true
}

output "argocd_client_secret" {
  description = "OIDC client secret for Argo CD."
  value       = zitadel_application_oidc.argocd.client_secret
  sensitive   = true
}

output "grafana_client_id" {
  description = "OIDC client ID for Grafana."
  value       = zitadel_application_oidc.grafana.client_id
  sensitive   = true
}

output "grafana_client_secret" {
  description = "OIDC client secret for Grafana."
  value       = zitadel_application_oidc.grafana.client_secret
  sensitive   = true
}

output "vaultsmith_client_id" {
  description = "OIDC client ID for Vaultsmith."
  value       = zitadel_application_oidc.vaultsmith.client_id
  sensitive   = true
}

output "vaultsmith_client_secret" {
  description = "OIDC client secret for Vaultsmith."
  value       = zitadel_application_oidc.vaultsmith.client_secret
  sensitive   = true
}

output "wanderer_client_id" {
  description = "OIDC client ID for Wanderer."
  value       = zitadel_application_oidc.wanderer.client_id
  sensitive   = true
}

output "wanderer_client_secret" {
  description = "OIDC client secret for Wanderer."
  value       = zitadel_application_oidc.wanderer.client_secret
  sensitive   = true
}

output "burrito_client_id" {
  description = "OIDC client ID for Burrito."
  value       = zitadel_application_oidc.burrito.client_id
  sensitive   = true
}

output "burrito_client_secret" {
  description = "OIDC client secret for Burrito."
  value       = zitadel_application_oidc.burrito.client_secret
  sensitive   = true
}

output "homepage_client_id" {
  description = "OIDC client ID for Homepage."
  value       = zitadel_application_oidc.homepage.client_id
  sensitive   = true
}

output "homepage_client_secret" {
  description = "OIDC client secret for Homepage."
  value       = zitadel_application_oidc.homepage.client_secret
  sensitive   = true
}

output "prometheus_client_id" {
  description = "OIDC client ID for Prometheus."
  value       = zitadel_application_oidc.prometheus.client_id
  sensitive   = true
}

output "prometheus_client_secret" {
  description = "OIDC client secret for Prometheus."
  value       = zitadel_application_oidc.prometheus.client_secret
  sensitive   = true
}

output "protect_stream_client_id" {
  description = "OIDC client ID for the Protect stream."
  value       = zitadel_application_oidc.protect_stream.client_id
  sensitive   = true
}

output "protect_stream_client_secret" {
  description = "OIDC client secret for the Protect stream."
  value       = zitadel_application_oidc.protect_stream.client_secret
  sensitive   = true
}

output "digarr_client_id" {
  description = "OIDC client ID for Digarr."
  value       = zitadel_application_oidc.digarr.client_id
  sensitive   = true
}

output "digarr_client_secret" {
  description = "OIDC client secret for Digarr."
  value       = zitadel_application_oidc.digarr.client_secret
  sensitive   = true
}

output "jellyfin_client_id" {
  description = "OIDC client ID for Jellyfin."
  value       = zitadel_application_oidc.jellyfin.client_id
  sensitive   = true
}

output "jellyfin_client_secret" {
  description = "OIDC client secret for Jellyfin."
  value       = zitadel_application_oidc.jellyfin.client_secret
  sensitive   = true
}

output "paperless_client_id" {
  description = "OIDC client ID for Paperless-ngx."
  value       = zitadel_application_oidc.paperless.client_id
  sensitive   = true
}

output "paperless_client_secret" {
  description = "OIDC client secret for Paperless-ngx."
  value       = zitadel_application_oidc.paperless.client_secret
  sensitive   = true
}

output "paperless_owner_subject" {
  description = "ZITADEL subject for the initial Paperless-ngx administrator."
  value       = zitadel_user_grant.paperless_owner.user_id
  sensitive   = true
}

output "jellystat_client_id" {
  description = "OIDC client ID for Jellystat."
  value       = zitadel_application_oidc.jellystat.client_id
  sensitive   = true
}

output "jellystat_client_secret" {
  description = "OIDC client secret for Jellystat."
  value       = zitadel_application_oidc.jellystat.client_secret
  sensitive   = true
}

output "radarr_client_id" {
  description = "OIDC client ID for Radarr."
  value       = zitadel_application_oidc.radarr.client_id
  sensitive   = true
}

output "radarr_client_secret" {
  description = "OIDC client secret for Radarr."
  value       = zitadel_application_oidc.radarr.client_secret
  sensitive   = true
}

output "radarr_owner_subject" {
  description = "ZITADEL subject of the only human account allowed to sign in to Radarr."
  value       = zitadel_user_grant.argocd_admin.user_id
  sensitive   = true
}

output "argocd_admin_role_key" {
  description = "Project role key to map to Argo CD administration."
  value       = zitadel_project_role.argocd_admin.role_key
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
