output "pve1_apply_token_id" {
  description = "Proxmox token identifier for the pve1 foundation provider."
  value       = proxmox_user_token.pve1_apply.id
}

output "pve1_apply_token_value" {
  description = "Sensitive token value. The host-side workflow syncs this to Infisical after apply."
  value       = proxmox_user_token.pve1_apply.value
  sensitive   = true
}

output "pve1_apply_acl_paths" {
  description = "ACL paths managed for the pve1 foundation token."
  value       = { for name, acl in proxmox_acl.pve1_apply : name => acl.path }
}
