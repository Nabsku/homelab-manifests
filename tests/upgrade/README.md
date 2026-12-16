# Replay a Deployment locally

Add `replay.yaml` beside the application's `app.yaml`:

```yaml
kustomize: {}
```

Use [Blackbox Exporter](../../platform/blackbox-exporter/replay.yaml) as an example
if kind needs patches. Review both revisions and patches before running: kind
can reach external services. Use synthetic data and no production credentials.

Use a trusted checkout. Argo CD fetches the checkout's HEAD for its own
bootstrap and both source commits from GitHub:

```sh
mise exec -- bash tests/upgrade/select.sh 4cf2824^ 4cf2824
mise exec -- bash tests/upgrade/run.sh 4cf2824^ 4cf2824 platform/cert-manager
```

Selection checks the application directory, its AppProject, the Argo CD bootstrap
and shared tests. The checkout supplies the enrollment, application name and
destination namespace (defaults to the name). Changes to the descriptor or
ApplicationSet, metadata overrides and other spec overrides are unsupported.

The runner applies each revision's project in turn. Both revisions must have a
successful Argo CD sync operation, Healthy status and a synced Deployment.
A project-only change can select an app without causing a new sync; that
doesn't count as an upgrade. Inspect the printed report directory for the
inputs and Chainsaw results. This checks source revisions, not rendered promotions.
