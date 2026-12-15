output "pve1_apply_token_id" {
  description = "Proxmox token identifier for the pve1 foundation provider."
  value       = proxmox_user_token.pve1_apply.id
}

output "pve1_apply_token_value" {
  description = "Sensitive token value, handed off to TF_VAR_proxmox_api_tokens in Infisical."
  value       = proxmox_user_token.pve1_apply.value
  sensitive   = true
}

output "pve1_apply_acl_paths" {
  description = "ACL paths managed for the pve1 foundation token."
  value       = { for name, acl in proxmox_acl.pve1_apply : name => acl.path }
}
