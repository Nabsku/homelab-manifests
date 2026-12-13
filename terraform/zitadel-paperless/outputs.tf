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
