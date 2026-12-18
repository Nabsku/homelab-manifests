# The runner can delete the lockfile but not the state object.
terraform {
  backend "s3" {
    bucket       = "nb-tofu-state-proxmox-access-par"
    key          = "homelab-proxmox-access/terraform.tfstate"
    region       = "fr-par"
    endpoints    = { s3 = "https://s3.fr-par.scw.cloud" }
    use_lockfile = true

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
