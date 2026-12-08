# cert-manager

This directory is the automated Argo CD configuration for cert-manager's
Cloudflare DNS-01 issuer. Automated pruning remains disabled.

- `ExternalSecret/cloudflare-dns-api-token` reads the Infisical key
  `CLOUDFLARE_DNS_API_TOKEN` and materializes it only in the `cert-manager`
  namespace.
- `ClusterIssuer/letsencrypt-cloudflare` uses the Let's Encrypt production ACME
  directory and the Cloudflare API token solver.
- The token must be scoped to the `wahner.dev` zone with `Zone - Zone - Read`
  and `Zone - DNS - Edit` permissions only.
  It must exist in Infisical before this Application is synced.

No API token, ACME account key, certificate, or private key is stored in Git.
