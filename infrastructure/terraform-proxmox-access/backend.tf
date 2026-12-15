# State lives in Backblaze B2, encrypted by OpenTofu before upload. B2 holds only
# ciphertext; the passphrase comes from Infisical through TF_VAR_proxmox_access_state_passphrase.
# B2 rejects the conditional writes that use_lockfile needs (HTTP 501), so this
# state is not locked: run one plan or apply for this root at a time.
terraform {
  backend "s3" {
    bucket       = "nb-tofu-state"
    key          = "homelab-proxmox-access/terraform.tfstate"
    region       = "us-east-005"
    endpoints    = { s3 = "https://s3.us-east-005.backblazeb2.com" }
    use_lockfile = false

    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
    use_path_style              = true
  }

  encryption {
    key_provider "pbkdf2" "state" {
      passphrase = var.proxmox_access_state_passphrase
    }

    method "aes_gcm" "state" {
      keys = key_provider.pbkdf2.state
    }

    state {
      method   = method.aes_gcm.state
      enforced = true
    }

    plan {
      method   = method.aes_gcm.state
      enforced = true
    }
  }
}

variable "proxmox_access_state_passphrase" {
  description = "Passphrase that encrypts this root's state and plans."
  type        = string
  sensitive   = true
}
