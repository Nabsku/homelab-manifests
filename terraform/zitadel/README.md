# ZITADEL service configuration

This root manages provider-backed ZITADEL resources only. Argo CD remains the
owner of the ZITADEL deployment, PostgreSQL, Kubernetes routes, and
ExternalSecrets. Burrito runs this root with OpenTofu in the `burrito-services`
tenant. The state lives under `homelab-zitadel/` in the B2 bucket
`nb-tofu-state`, encrypted by OpenTofu with the passphrase in
`TF_VAR_zitadel_state_passphrase`. B2 cannot lock state, so never plan or apply
this root locally while Burrito runs it.

The existing organization is adopted through the Terraform import block. Its
ID and current name, and the administrator's login name, are injected at
runtime; none of them belongs in Git. The root
then manages the platform project and its applications, plus separate Jellyfin,
Jellystat and Digarr projects. The configured human administrator has a grant in
each project. The root also owns the organization-scoped Terraform machine
identity. Jellyfin, Jellystat and Digarr check for an active grant in their own
project, so a grant in the shared platform project alone does not grant access.
An active grant with no roles still passes this check; delete or deactivate the
grant to block new logins.

## Household access

For ordinary household access, assign `wanderer_user` and `grafana_viewer` in
the platform project, plus `jellyfin_user` in the Jellyfin project. Keep human
account details and native application account links out of Git.

The shared platform grant also permits Homepage and the Protect stream.
Grafana admits only `grafana_admin` and `grafana_viewer`, mapping the latter to
Viewer. Burrito separately requires `burrito_operator` at login.
Do not copy the administrator's grant or assign organization membership,
`admin`, `grafana_admin`, `vaultsmith_operator`, `burrito_operator` or
`prometheus_operator` to a household account. Jellystat and Digarr require
separate project grants.

The application callback URLs are:

- Argo CD: `https://argocd.apps.homeops.wahner.dev/auth/callback`;
- Grafana: `https://grafana.apps.homeops.wahner.dev/login/generic_oauth`;
- Vaultsmith: `https://vaultsmith.apps.homeops.wahner.dev/auth/callback`;
- Wanderer: `https://wanderer.apps.homeops.wahner.dev/login/redirect`;
- Burrito: `https://burrito.apps.homeops.wahner.dev/auth/callback`;
- Homepage: `https://homepage.apps.homeops.wahner.dev/api/auth/callback/homepage-oidc`;
- Prometheus: `https://prometheus.apps.homeops.wahner.dev/oauth2/callback`;
- Protect stream: `https://protect-stream.apps.homeops.wahner.dev/oauth2/callback`;
- Digarr: `https://digarr.apps.homeops.wahner.dev/oauth2/callback`;
- Jellyfin: `https://jellyfin.apps.homeops.wahner.dev/sso/OID/redirect/zitadel`;
- Jellystat: `https://jellystat.apps.homeops.wahner.dev/oauth2/callback`;
- Radarr: `https://radarr.apps.homeops.wahner.dev/signin-oidc`.

## Authentication

The provider reads `TF_VAR_zitadel_jwt_profile_json`. The first controlled run
uses a temporary organization-scoped `ORG_OWNER` JWT profile. After the run,
copy the sensitive `terraform_machine_key` output through the approved secret
handoff into Infisical, switch the runner to that profile, and revoke the
temporary profile.

The generated machine key is intentionally retained in the encrypted state
for this bootstrap design. Do not print it, commit it, or materialize it as a
Kubernetes Secret in Git.

After the app layer applies, copy each sensitive client ID and secret output
to its Infisical path. Grafana, Vaultsmith, Burrito, Homepage, and the Protect
stream consume those paths through External Secrets. Wanderer is configured once
in the PocketBase admin UI, because its current upstream image does not expose
OAuth provider settings as environment variables. Store Jellyfin's client ID
and secret as `JELLYFIN_OIDC_CLIENT_ID` and `JELLYFIN_OIDC_CLIENT_SECRET` in
`prod:/kubernetes/Jellyfin`; configure the Jellyfin plugin's retained native
state separately. Jellystat's proxy reads `JELLYSTAT_OIDC_CLIENT_ID` and
`JELLYSTAT_OIDC_CLIENT_SECRET` from `prod:/kubernetes/Jellystat`. Digarr's
proxy reads `DIGARR_OIDC_CLIENT_ID` and `DIGARR_OIDC_CLIENT_SECRET` from
`prod:/kubernetes/Digarr`. Prometheus uses the existing platform project.
Terraform adds `prometheus_operator` to the managed administrator's existing
platform grant. See [the proxy access policy](../../platform/prometheus-auth)
for login requirements. The proxy reads
`PROMETHEUS_OIDC_CLIENT_ID` and `PROMETHEUS_OIDC_CLIENT_SECRET` from
`prod:/kubernetes/Prometheus`, alongside a separate random cookie secret.
Never place the values in Git, logs, or command arguments.

Radarr reuses the platform project without adding roles or grants. Radarr itself
admits only the configured administrator's ZITADEL subject. Before the Radarr
rollout, write these sensitive outputs to Infisical `prod:/kubernetes/Radarr`:

- `radarr_client_id` as `RADARR_OIDC_CLIENT_ID`;
- `radarr_client_secret` as `RADARR_OIDC_CLIENT_SECRET`;
- `radarr_owner_subject` as `RADARR_OIDC_OWNER_SUBJECT`.

## Validation

```sh
tofu -chdir=terraform/zitadel fmt -check -recursive
tofu -chdir=terraform/zitadel init -backend=false -input=false
tofu -chdir=terraform/zitadel validate
```

The state, the B2 credentials and the runtime variables must exist before the
Burrito layer is merged. Burrito reads this repository anonymously over HTTPS through the
`homelab-manifests` TerraformRepository. The repository defaults to
`autoApply: true`, but the ZITADEL layer sets `remediationStrategy.autoApply:
false`, so Burrito only plans and an apply needs an explicit run. ZITADEL keeps
zero automatic retries and the existing `prevent_destroy` guards. Applies do
not perform the Infisical credential handoffs described above.
