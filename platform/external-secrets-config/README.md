# External Secrets desired state

This Kustomization owns:

- `Namespace/external-secrets`
- `ClusterSecretStore/homelab-infisical`
- `ExternalSecret/argocd-repository` in the `argocd` Namespace
- `ExternalSecret/argocd-oidc` in the `argocd` Namespace

The store uses Infisical Cloud Universal Auth through the out-of-band
`Secret/infisical-machine-identity` and is restricted to consumers in the
`argocd`, `burrito-services`, `burrito-system`, `cert-manager`,
`github-runners`, `kubiosity-runners`, `longhorn-system`, `monitoring`, `tailscale`, `vaultsmith`,
`wanderer`, and `zitadel` Namespaces. The
ExternalSecret reads `ARGO_REPOSITORY_SSH_PRIVATE_KEY` and materializes
`Secret/homelab-git-repository` at runtime with Argo CD's repository label. Git
contains only references and templating metadata. The OIDC ExternalSecret reads
`ARGOCD_OIDC_CLIENT_ID` and `ARGOCD_OIDC_CLIENT_SECRET` and materializes the
Argo CD OIDC credential reference at runtime.

Workload and platform ExternalSecrets read values from the same read-only
Infisical scope. Materialized Secret manifests, push/write-back resources, and
credential values remain prohibited in Git.
