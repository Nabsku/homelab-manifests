# Replay a Deployment

Set the replay mode in the application's `app.yaml`:

```yaml
replay: local
```

Both `local` and `offsite` run fresh installs and rendered upgrades in kind.
Omit the field to leave an app unenrolled. Add a sibling `replay.yaml` only
for Kustomize patches, as in [Blackbox Exporter](../../platform/blackbox-exporter/replay.yaml).
Review both revisions and patches before running: kind
can reach external services. Use synthetic data and no production credentials.

Use a trusted checkout with Python 3.11 or newer. Run `mise run replay-selection`
for the offline selection tests, type checks and linting.
Argo CD fetches the checkout's HEAD for its own
bootstrap and the candidate source commit from GitHub:

```sh
mise exec -- python3 tests/upgrade/offsite/selection.py 4cf2824^ 4cf2824
mise exec -- python3 tests/upgrade/replay.py 4cf2824^ 4cf2824 platform/cert-manager
```

Selection checks the application directory, its AppProject and the Argo CD
bootstrap. Runner changes alone do not trigger installs. The checkout supplies
the enrollment, application name and destination namespace (defaults to the
name). ApplicationSet changes, metadata overrides and unrelated descriptor
changes are unsupported.

Source installs without descriptor overrides render only in Argo CD. For apps
with overrides and for rendered promotions, the runner detects blue-green
Rollouts in the candidate manifests. Each Deployment
workloadRef and its active and preview Services determine the exact replica and
selector fields allowed in `ignoreDifferences` with `RespectIgnoreDifferences=true`.
No separate Rollout enrollment is needed. The replay installs the trusted
Rollouts chart without the Gateway plugin or Prometheus integration and checks
each stable hash and its ready active endpoints. Changes between two Rollout
pod hashes also require successful pre-promotion analysis. The initial adoption
has no previous Rollout revision to compare. The controller comes from the
trusted checkout, so this does not test controller upgrades.

Source PRs install only the proposed merge and its AppProject in an empty
cluster. Every install and upgrade must show a successful Argo CD sync for
the expected revision, Healthy status and a synced Deployment. The printed
report directory contains the inputs and Chainsaw results.

## Application checks

For checks beyond readiness, add `tests/upgrade/checks/<app name>.sh` in the
trusted checkout. The runner calls the same Bash script in the disposable
cluster context after each sync:

- `seed` creates and reads synthetic data on a fresh install.
- `verify` checks the existing data after an upgrade without recreating it.

The runner copies sibling Python and JavaScript probes with the script.
[Digarr](checks/digarr.js) runs in Bun inside the application container and
checks the locale saved during seed.

Exit nonzero on failure. Stateless apps can run the same functional probe
in both phases. For example, [Blackbox Exporter](checks/blackbox-exporter.sh)
probes a local endpoint. [Grafana](checks/grafana.sh) checks database health
and reads a dashboard created only during seed. It keeps the Recreate strategy
and a persistent volume backed by local storage in kind or Longhorn V2 on
Talos. Both runs omit SSO, plugin downloads and operator-managed resources.
[Paperless](checks/paperless.py) checks PostgreSQL
over TLS, checks for pending Django migrations and reads back a synthetic tag.
It uses the application's PostgreSQL image and Redis sidecar with one
CloudNativePG instance on disposable storage. The operator comes from the
trusted checkout for source installs and the production baseline for upgrades.
The replay excludes replication, external backups and SSO.

The cert-manager replay installs the ServiceMonitor CRD from kube-prometheus-stack
before Argo CD syncs the application. Fresh installs use the trusted checkout;
rendered upgrades use the production baseline and check that the CRD did not
change during replay. This checks resource admission, not Prometheus scraping.

The cert-manager check installs approver-policy from the same trusted source as
its other dependencies. Only the `default/replay` issuer and `replay.invalid`
DNS name are in scope. With automatic approval disabled, the check also verifies
that approver-policy approved the new request.

## Rendered promotions

For changes to `<path>/manifest.yaml`, the runner installs and seeds the
production revision, then syncs the candidate in the same cluster and checks
that the data survived. If the trusted patches produce identical manifests,
the runner records the skip in `revisions.txt` instead of waiting for a sync
that Argo CD will not perform. Both revisions use the trusted AppProject. From a trusted
source checkout, use the production base and proposed **rendered** commits:

```sh
mise exec -- python3 tests/upgrade/replay.py "$BASE" "$CANDIDATE" platform/blackbox-exporter rendered
mise exec -- python3 tests/upgrade/baseline.py "$BASE" origin/environments/prod platform/blackbox-exporter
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

## Advisory offsite replay

Use `replay: offsite` for apps that also support a disposable Talos node.
The offsite check selects same-repository image promotions. It
compares the merge with its production parent, checks that the proposed
application tree matches the merge, and accepts only pinned image changes plus
hydration metadata or README changes. The runner and tool definitions
come from the selected main commit, never from the proposal. By default only
the Deployment container named after the app may change image, within the
same repository. cert-manager uses a separate check for its coordinated pins.

Before provisioning in `fsn1`, the runner selects the lowest hourly rate
among available types for the image builder (CX23 or CPX22) and the Talos
node (CX33 or CPX32, or CX43 or CPX42 when running Longhorn). If either
pair is unavailable, the replay stops. The builder is deleted before
the Talos node starts.

The disposable Talos node runs Cilium and the same rendered replay.
If the baseline declares a PVC or a CloudNativePG cluster with storage,
the runner attaches a raw Hetzner volume and installs Longhorn from the
trusted checkout. The replay's `standard` class uses the V2 engine with one
replica and no backup target. Teardown removes the node before deleting
the detached volume. This tests persistence across upgrades, not failover.

Paperless checks both image references, the replacement
pod, volume identities and a [synthetic document](offsite/paperless/check.py).
For cert-manager, the
controller image must change. The replay verifies that a self-signed
certificate survives the upgrade and a second certificate can be issued.
Reports include commit IDs and checksums, not certificate or key data.
Offsite checks do not replace the required `Production replay` result.

For Talos-only assertions, add `tests/upgrade/offsite/<app>/check.sh`.
It receives `seed` or `verify` after the shared application check.

Set the repository variable named after the directory (uppercase, hyphens
replaced by underscores, then `_OFFSITE`) to `true`, for example
`CERT_MANAGER_OFFSITE`. All offsite replays share the
protected `offsite-replay` environment with reviewer approval
and a dedicated staging `HCLOUD_TOKEN`.

## Infrastructure-only lab

Use a reviewed checkout, Docker, the pinned tools in the root and offsite
mise files, and a dedicated empty staging project. With `HCLOUD_TOKEN` set,
run `python3 -u tests/upgrade/offsite/run.py --infra-only` from the repository
root. This creates cloud resources. Run only one lab or replay at a time.
The lab verifies Talos, Cilium and DNS policy, then tears down without
installing Longhorn or running an application replay.

The lab allows 10 minutes for setup and verification. Application replay
adds 24 minutes. Both reserve five more minutes for teardown. The lease
expires at the overall deadline, not at the end of each provisioning step.
The 45-minute workflow leaves six minutes outside the runner for Actions
setup, freshness checks and artifact upload.

On failure, inspect `failure.json` for the stage, controller conditions and
warning categories. Raw messages, resource names and Secret events are
excluded. If a query times out, check the management API. Verify cleanup
before retrying or changing the runner, lease or workflow budgets.
