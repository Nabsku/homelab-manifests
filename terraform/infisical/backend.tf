# B2 does not support conditional lockfile writes. The GitHub workflow is the sole writer.
terraform {
  backend "s3" {
    bucket       = "nb-tofu-state"
    key          = "homelab-infisical/terraform.tfstate"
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
      passphrase = var.infisical_state_passphrase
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

variable "infisical_state_passphrase" {
  description = "Passphrase that encrypts this root's state and plans."
  type        = string
  sensitive   = true
}
