# Replay a Deployment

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

Selection checks the application directory, its AppProject and the Argo CD
bootstrap. Runner changes alone do not trigger upgrades. The checkout supplies
the enrollment, application name and destination namespace (defaults to the
name). Changes to the descriptor or ApplicationSet, metadata overrides and
other spec overrides are unsupported.

The runner applies each revision's project in turn. Both revisions must have a
successful Argo CD sync operation, Healthy status and a synced Deployment.
A project-only change can select an app without causing a new sync; that
doesn't count as an upgrade. Inspect the printed report directory for the
inputs and Chainsaw results.

## Rendered promotions

The same enrollment covers changes to `<path>/manifest.yaml`. From a trusted
source checkout, use the production base and proposed **rendered** commits:

```sh
mise exec -- bash tests/upgrade/run.sh "$BASE" "$CANDIDATE" platform/blackbox-exporter rendered
mise exec -- bash tests/upgrade/check-baseline.sh "$BASE" origin/environments/prod platform/blackbox-exporter
```

Fetch the current production ref before checking the baseline. Every PR to
`environments/prod` must pass `Production replay` before a manual or automatic
merge. The workflow compares the proposed merge with its production parent.
It replays changed enrolled manifests and runs the dedicated CloudNativePG
test if its manifest changes. If neither applies, successful selection is enough.

The workflow checks that each proposed app matches the merge and rechecks
production inputs after replay. If the baseline changed, update the proposal
against current production and run the replay again.

Rendered branches have no AppProjects or Kustomizations. The replay uses the
trusted checkout's AppProject and gives Argo CD a temporary Git repository
inside kind. Each commit contains the original manifest and a Kustomization
that loads it so the same kind patches apply. `revisions.txt` maps each
original commit and manifest blob to the commit Argo CD synced.
