# Monitoring phase 1

This slice installs the metrics and alerting foundation through the pinned
`kube-prometheus-stack` Helm chart.

## Included

- Prometheus Operator and CRDs.
- One Prometheus replica with 15 days of local retention and a 40 GB retention cap.
- Two Alertmanager replicas with Longhorn-backed state.
- Grafana Cloud IRM notifications and an external Alertmanager heartbeat.
- Grafana with the chart's default dashboards, a private ClusterIP service, and
  native ZITADEL OIDC login.
- kube-state-metrics in the Restricted `monitoring` namespace.
- ARC controller and listener metrics scraped by Prometheus through PodMonitors.
- CloudNativePG operator and ZITADEL database metrics discovered by labeled
  PodMonitors.
- Longhorn manager metrics scraped through the chart-generated ServiceMonitor.
- Backblaze B2 bucket usage, prefix breakdowns and collection status in Grafana.
- Longhorn alerts for missing scrapes, degraded or faulted volumes, replica
  failures, unavailable nodes or disks, scheduled or actual storage pressure,
  and read-only volumes.
- Native ZITADEL database backup/WAL alerts and per-claim freshness alerts for
  the nine approved Longhorn nightly config backups.
- ARC alerts for missing metrics, missing listeners, stalled assigned jobs, and
  failed ephemeral runners, plus Kubiosity job-result alerts with separate
  production-publication urgency.
- A pinned blackbox exporter and an in-cluster HTTPS Probe of Kubiosity's
  published health-age heartbeat (not an external failure-domain monitor).
- Verified HTTPS readiness probes for ZITADEL, Grafana and Argo CD, with
  availability, missing-data and shared gateway certificate-expiry alerts.
- Metrics scraping is allowed only from the Prometheus pod to listener pods on
  port 8080; runner pods remain deny-ingress.
- Metrics Server chart `3.13.1` / application `0.8.1` in its own Restricted namespace, providing `metrics.k8s.io` for `kubectl top` and autoscaling consumers.
- node-exporter in the dedicated `node-exporter` namespace with explicit resource
  budgets.
- Server-side apply for the chart's large CRDs.

The chart's PVC filesystem-filling rules cover mounted volume capacity; Longhorn
replica disk consumption includes snapshots and is not filesystem usage.

Grafana uses the ZITADEL `grafana_admin` project role as its Grafana
administrator role and `grafana_viewer` for read-only access. Only members of
these groups can sign in through OIDC; neither grants Grafana server
administration. Its OIDC client ID and secret are read from the
`grafana-oidc` ExternalSecret; the required Infisical keys are:

- `/kubernetes/Grafana/GRAFANA_OIDC_CLIENT_ID`;
- `/kubernetes/Grafana/GRAFANA_OIDC_CLIENT_SECRET`.

Grafana starts ZITADEL sign-in automatically. To use the local login form,
open `https://grafana.apps.homeops.wahner.dev/login?disableAutoLogin=true`.

Grafana has one replica and a ReadWriteOnce volume. For normal updates, its
Recreate strategy waits for the old pod to stop before starting a replacement,
so updates temporarily interrupt Grafana.

Grafana selects the separately managed `grafana-config-v2` claim: 5Gi on
`longhorn-v2`, with three storage replicas and Retain reclamation. Its labels
enroll this current claim in the existing nightly B2 backups. The Helm chart
does not create its own PVC. Prometheus and Alertmanager keep their existing
claims and replica counts.

The chart uses `grafana-admin` instead of generating an admin password on each
render. Its password comes from `/kubernetes/Grafana/GRAFANA_ADMIN_PASSWORD`;
the username remains `admin`. This account also authenticates the chart's
dashboard and datasource reload sidecars, so disabling initial admin creation
would change monitoring behavior. Preserve the current database credential
during migration, or approve a separate Grafana CLI password reset. A new
Secret alone does not reset an existing Grafana database password.

## Alert delivery

Alertmanager sends alert names, labels and annotations to Grafana Cloud IRM.
Most warnings and informational alerts are grouped by namespace and severity;
critical alerts are also grouped by alert name. Longhorn warnings are grouped
separately by alert name, severity and PVC namespace when present. A new warning
in an open group can update that group without a separate phone notification.
IRM's default escalation chain uses normal mobile push for every alert; it does
not request a Do Not Disturb override. The chart's normal inhibition rules remain
enabled.

The `alertmanager-grafana-irm` ExternalSecret reads the webhook and heartbeat
URLs from Infisical Production under `/kubernetes/Grafana`, using
`GRAFANA_IRM_WEBHOOK_URL` and `GRAFANA_IRM_HEARTBEAT_URL`. The URLs are
credentials: do not print them or commit them. Alertmanager reads the mounted
files on each send. ESO refreshes hourly; allow for Secret projection as well
when rotating them. Verify delivery with the replacement before revoking the
old integration, and retain the required trailing slash on each URL.

The always-firing `Watchdog` sends a heartbeat every 5 minutes. Set the IRM
heartbeat timeout to 15 minutes: this initial margin allows two scheduled sends
to be missed, with detection after the timeout and IRM's processing delay. It
is not based on a measured delivery distribution; observe the cadence and
adjust both settings if normal delays cause false alarms or detection is too
slow. A resumed heartbeat resolves the IRM group. This checks the Watchdog path
to the heartbeat endpoint, not the separate normal webhook, an IRM outage, or
a phone that suppresses notifications. Test a normal alert's delivery and
resolution separately.

IRM documents a limit of 300 incoming alerts per integration and 900 per
organization in 5 minutes. It returns HTTP 429 and does not replay excess
requests; this Alertmanager webhook does not retry 429. Check Alertmanager
notification errors and IRM's integration activity during a storm. An alert
about a failed receiver cannot itself report through that same failed receiver.
See [IRM rate limits](https://grafana.com/docs/grafana-cloud/observe-and-act/respond-to-incidents/reference/rate-limits/).

The chart's kube-proxy alert rules are disabled because this cluster uses
Cilium's kube-proxy replacement instead of kube-proxy.

## Security boundaries

Longhorn's manager ingress policy allows only its internal components. An
additive NetworkPolicy in `longhorn-system` also allows TCP 9500 from pods with
both `app.kubernetes.io/name: prometheus` and
`prometheus: kube-prometheus-stack-prometheus` in the `monitoring` namespace.
The namespace and pod selectors form one peer, so both must match. Longhorn's
internal allowances and all other ports remain unchanged.

Grafana runs as UID/GID `472` with a Restricted-compatible container security
context. Its root `init-chown-data` container is disabled; the Grafana pod
security context applies the Longhorn volume group on mount.

Node-exporter requires host networking, host PID access, and read-only host
filesystem mounts to collect node metrics. It therefore runs only in the
dedicated `node-exporter` namespace, whose `privileged` enforcement is an
explicit and isolated exception. The node-exporter container remains non-root,
read-only, drops all capabilities, binds only the node host address, and exposes
a ClusterIP service. Ordinary pod NetworkPolicy does not protect host-network
pods. Cilium's host firewall on `ens18` and the `node-exporter-host` policy
deny network peers TCP 9100 unless they have both the `monitoring` namespace
and `app.kubernetes.io/name: prometheus` labels. The policy does not default-deny
other host traffic; the firewall datapath still needs live connectivity checks.
Trusted local host access is not a pod-isolation boundary.
Its ServiceMonitor carries the
`release: kube-prometheus-stack` selector label and is discovered by Prometheus
across namespaces.

Before approving rollout, follow Cilium's host-firewall audit procedure on
each node. Verify API, Talos and node connectivity, successful Prometheus
scrapes, and denied TCP 9100 from an ordinary pod and a LAN client before
enforcing the policy. Audit mode is temporary and resets on agent restart:
<https://docs.cilium.io/en/stable/security/host-firewall/>.

Controller-manager and scheduler stay on localhost. Dedicated node-local Envoy
Pods expose the same node-address ports with cert-manager-managed serving
certificates. Prometheus verifies the certificate chain and service DNS name
before sending its existing bearer credential. The upstream connection remains
trusted, unverified loopback; local host-network processes are still trusted.
The existing `control-plane-metrics-host` firewall policy remains unchanged.

See [control-plane metrics](../control-plane-metrics/README.md) for certificate
renewal, namespace isolation, the staged single-node rollout, firewall
qualification and rollback. Do not apply the old direct-listener bind change.
This source candidate does not establish deployment or live renewal success.

Metrics Server runs separately in the Restricted `metrics-server` namespace. Its
aggregated API certificate is created and rotated by cert-manager, and the
APIService receives its CA bundle through cert-manager's injector. Kubelet
connections use the cluster CA from the namespace-projected `kube-root-ca.crt`
ConfigMap and prefer node `InternalIP` addresses. The catalog contains no
`--kubelet-insecure-tls` fallback.

The homelab, Kubiosity heavy and Kubiosity Workspace scale sets each have a
listener PodMonitor and per-scale-set ARC alerts; a healthy pool cannot mask a
missing listener in another. The controller scrape has one shared availability
alert. ARC creates these listeners
in `arc-systems`; their ingress is restricted to Prometheus on port 8080, while
runner pods remain deny-ingress in their own namespaces. ARC's metric `namespace`
label is stored as `exported_namespace` because the scrape target supplies the
pod namespace. Controller listener metrics use the listener name and namespace,
while runner and listener metrics use the scale-set name and namespace. Missing
listener targets alert separately from discovered targets that fail a scrape.

The ARC alerts use a 10-minute window for missing listeners and stalled queues.
The merged validation run completed in 1m40s, including runner startup, so this
window leaves room for normal cold starts while still surfacing a stuck queue.
Failed-runner alerts use 5 minutes because repeated provisioning failures need
faster attention. These rules use the Alertmanager delivery route above.

## Critical-service availability

The existing blackbox exporter probes these canonical HTTPS readiness paths:

| Service | Path |
| --- | --- |
| ZITADEL | `https://zitadel.apps.homeops.wahner.dev/debug/ready` |
| Grafana | `https://grafana.apps.homeops.wahner.dev/api/health` |
| Argo CD | `https://argocd.apps.homeops.wahner.dev/healthz` |

The `homelab_https` module requires verified TLS and HTTP 200, rejects redirects,
and uses IPv4 without protocol fallback. It sends no credentials. These checks
cover DNS, TLS, the LAN Gateway and the readiness endpoint from inside the
cluster. They do not test a complete SSO transaction, browser session, external
failure domain or Tailscale data plane. The native readiness paths avoid treating
a successful login-page redirect as application health.

Exporter egress adds only the three DNS names and the existing LAN Gateway proxy
identity on TCP 10443, after Service translation from HTTPS 443. Its Prometheus-
only ingress, existing Kubiosity DNS/HTTPS access and all other policies remain
unchanged. Kubiosity retains its separate module and alerts. Adding the module
can roll the exporter Pod; no application or control-plane restart is needed.

| Alert | Condition | Hold / severity |
| --- | --- | --- |
| `HomelabServiceProbeFailing` | A configured probe reports failure | 5m / critical |
| `HomelabServiceProbeMissing` | A service's `probe_success` series is absent, even if the others work | 10m / warning |
| `HomelabGatewayCertificateExpiring` | A successful probe sees less than 14d of certificate lifetime | immediate / warning |

Missing-data timing is subject to Prometheus staleness; it is not a strict
deadline measured from the last successful sample. All three routes use
`apps-wildcard-tls`, so certificate observations reduce to one warning rather
than three duplicates. Failed probes use the availability alert instead of a
potentially stale certificate observation. These alerts use existing IRM routing;
deploying them does not prove notification or phone delivery.

The owner approved one-minute probes, the existing 10s module deadline,
five-minute failure and ten-minute absence holds, and the 14d certificate warning
as initial policy. The 15s scrape allowance matches the existing Kubiosity Probe.
These are not measured reliability
targets. On 2026-11-04, Mac-to-LAN verified requests to the three paths took
0.045–0.183s; that is not exporter-Pod latency or a tail-latency distribution.
The certificate's native renewal was scheduled 30d before expiry, leaving the
14d warning inside that renewal window. A module timeout yields a failed probe;
an exporter scrape timeout can remove probe data. Inspect `probe_duration_seconds`,
scrape errors and native certificate status before revising the module, Probe
and alert settings together; never extend a budget silently.

## Kubiosity operational alerts

All new alerts carry `team: kubiosity` and `service: kubiosity`, plus the existing
`component` and `severity` conventions. They use the Alertmanager delivery
route above.

| Alert | Meaning / hold time | Severity |
| --- | --- | --- |
| `KubiosityCIJobFailed` | Non-production job completion with a non-success result observed in the last 15m; includes `workspace.yml`, `exporter-proof.yml` and any other Kubiosity workflow on this scale set. No additional hold. | warning |
| `KubiosityProductionPublishFailed` | Same detection for `.github/workflows/production-publish.yml`; `workflow_class: production` permits higher-urgency routing (other jobs use `workflow_class: ci`). No additional hold. | critical |
| `KubiosityHealthStale` | Successful probe with a positive Last-Modified timestamp older than 13h, for 15m. | critical |
| `KubiosityHealthLastModifiedMissing` | Successful probes but timestamp absent or non-positive for 1h: the age heartbeat is blind. | warning |
| `KubiosityHealthProbeFailing` | `probe_success == 0` for 30m (DNS/TLS/HTTP/egress failure, including redirects). | critical |
| `KubiosityHealthProbeMissing` | No `probe_success` series for 30m (discovery/exporter/scrape failure). | critical |

### CI metric contract and limitations

The pinned ARC `0.15.0` [values](https://github.com/actions/actions-runner-controller/blob/gha-runner-scale-set-0.15.0/charts/gha-runner-scale-set/values.yaml)
and [listener source](https://github.com/actions/actions-runner-controller/blob/gha-runner-scale-set-0.15.0/cmd/ghalistener/metrics/metrics.go)
support `gha_completed_jobs_total` with `repository`, `organization`,
`job_workflow_ref`, `job_workflow_name`, `job_name`, `job_result`, `event_name`.
Only these labels are enabled: no runner ID/name, run ID, or workflow-target
label. `job_workflow_ref` still contains branch/PR refs and increases cardinality;
keep it on this counter only, not histograms. `job_workflow_name` is the parsed
filename without extension (`production-publish`), not the workflow's display
name. Job/workflow/result labels are preserved in alerts and summaries.

ARC copies `JobCompleted.Result` without normalization or a closed enum. The
pinned ARC [test](https://github.com/actions/actions-runner-controller/blob/gha-runner-scale-set-0.15.0/cmd/ghalistener/metrics/metrics_test.go)
uses `success`; its pinned `actions/scaleset` dependency
[documents `canceled` (one L)](https://github.com/actions/scaleset/blob/9b2803251ede/README.md#troubleshooting).
Do not assume the Actions REST conclusion `cancelled` is the only spelling.
The rule accepts any non-empty result except case-insensitive
`success|succeeded|skipped|neutral`, covering failure/failed, canceled/cancelled,
timed_out and future error strings. Intentional cancellations and canceled
assignment requeues can alert: check GitHub Actions before retrying.

Counters are created at the first completion, already at 1. The recording rule
combines a 15m increase with positive series absent 15m ago, so a first failure
is not silently missed. Listener restarts or a scrape gap can therefore re-alert
a previously seen nonzero counter; this is an observation signal, not an
exactly-once job ledger. It covers jobs delivered to both Kubiosity scale sets, not
hosted-runner jobs, jobs never assigned by GitHub, or events lost during a
listener outage. The existing ARC availability/queue rules remain essential.
The CI alert's scale-set label follows the workflow routing: `workspace` uses
`kubiosity-ci-amd64`; other CI and all production jobs retain `kubiosity-amd64`.

### Published health-age contract and threshold receipt

`prometheus-blackbox-exporter` chart `11.20.2` / exporter `v0.29.1` is pinned to
the Quay image index digest, which includes the verified Linux/AMD64 manifest.
`Probe/kubiosity-published-health`
uses module `kubiosity_health`, every 1m with a 15s scrape timeout (10s probe
budget), targeting only `https://kubiosity.wahner.dev/data/health.json`. It uses
HTTPS GET, validates TLS, requires HTTP 200 and does not follow redirects.
The 1m interval leaves headroom within Prometheus's 5m instant-selector lookback
and 30s evaluation cadence: samples are timestamped at scrape start but become
visible only at completion. A 5m scrape interval could create selector gaps while
a slow probe completes, resetting alert `for:` timers. The 15m/1h/30m holds and
13h age budget are independent of the scrape interval; they measure sustained conditions, not scrape counts.
Blackbox's `probe_http_last_modified_timestamp_seconds` parses the response's
Last-Modified header; it is **not** the scrape time or JSON-body parsing.

**13h budget (revised 2026-10-25 from a provisional 18h).** Owner D71 sets
refresh every 6h, Cloudflare cron `17 */6 * * *`; health is written at the end of
each run. The first steady-state scheduled refresh,
[40220545088](https://github.com/Nabsku/Kubiosity/actions/runs/40220545088),
reused all 171 releases and took **7m37s end to end** (producer 2m33s). The budget
is two missed 6h cycles + 0.5h run allowance + 0.5h slack = 13h, then a 15m hold.
A rare mass rebuild (148 re-executions took 4h15m in
[40067869819](https://github.com/Nabsku/Kubiosity/actions/runs/40067869819))
still stays under ~10.5h without a missed cycle; a mass rebuild plus a missed
slot alerts, as intended. Revise the seconds expression and this budget together
if the cadence, tolerated missed cycles or measured run durations change.

The existing `monitoring` namespace is Restricted and already permitted by the
AppProject; no new namespace or storage is needed. The exporter is non-root,
read-only-rootfs, drops ALL capabilities, has no service-account token, and has
CPU/memory requests and limits. Its Cilium policy default-denies ingress/egress
for **only exporter pods**: Prometheus pods may reach TCP 9115; DNS is limited to
CoreDNS TCP/UDP 53 for `kubiosity.wahner.dev` (pod `ndots: 1` resolves this public
name first); HTTPS egress is limited to that exact FQDN on TCP 443. No wildcard
Internet CIDR or namespace-wide monitoring restriction is introduced. Like other
Cilium FQDN policies, enforcement ultimately permits resolved IPs, which may be
shared by Cloudflare tenants; it is not an HTTP-host authorization boundary.
There is no public exporter Service/route. Prometheus is not egress-isolated in
this namespace. Both the live Prometheus CR and chart defaults select Probes
and rules with `release: kube-prometheus-stack` across all namespaces; both new
resources carry that label.

### Owner deployment order (no sync performed by this change)

1. Deploy the separate Kubiosity Worker change that sets `Last-Modified` on
   `/data/health.json` to the **health record's last write time**, not request time.
   Confirm the production URL returns HTTP 200 with that header.
2. Merge this GitOps PR when approved. The eventual chart/config Applications
   reconcile independently; temporary missing-probe conditions during install
   must settle before their 30m hold. Verify the Probe target and loaded rules in
   Prometheus, successful scrapes, a positive timestamp, and Cilium connectivity.
3. Verify that `helm-apps` reconciles `kubiosity-runners` and applies its
   listener metrics settings. Verify listener labels and counters on subsequent
   jobs. A merge alone does not prove the counter is active.
4. Verify the Alertmanager delivery route above, including
   `workflow_class: production` / `severity: critical` alerts.

The missing-header alert is deliberately **not gated off**: otherwise an omitted
Worker deployment could leave the heartbeat blind indefinitely. **Until the
Worker header change is deployed, `KubiosityHealthLastModifiedMissing` is
expected to fire after 1h of successful probes.** Deploy the Worker first rather
than deleting the rule; an owner-managed temporary silence may cover a known
staged rollout. Failed probes and absent series alert separately instead of
pretending the health timestamp is fresh. These in-cluster checks cannot report
a total cluster/Prometheus outage themselves; the IRM heartbeat monitors the
Watchdog-to-heartbeat path from outside the homelab, not the normal receiver.

## Backup health alerts

The [Promstack backup rules](https://github.com/Nabsku/homelab-manifests/blob/main/platform/kube-prometheus-stack/backup-health.yaml)
use the existing CNPG PodMonitor, Longhorn ServiceMonitor and kube-state-metrics.
They add no exporter, scrape port, RBAC or credential access. Notifications use
the IRM routes above; a grouped warning does not guarantee a separate phone
notification.

### Initial budgets (owner approved, 2026-11-03)

| Signal | Budget and action |
| --- | --- |
| CNPG nightly base backup | Starts 02:00 UTC; warn at 03:00 UTC if the last available backup predates that start. |
| Each selected Longhorn config claim | Starts 03:00 UTC; warn at 04:00 UTC if its last backup predates that start. |
| Recorded backup failure | Warn after 5m if no newer successful backup/run is recorded. |
| Primary WAL archive failure | Critical after the last failure remains newer than the last archive for 10m. |
| Primary WAL archive progress | Critical if WAL stays pending for 10m with an unchanged archive timestamp. No idle-age-only alert. |
| Required metrics | Critical after 10m without native backup timestamps, a complete primary WAL metric set, a selected claim's Longhorn timestamp, or the Longhorn CronJob schedule/creation metrics. |

The 1h completion allowance is an approved **initial policy**, not a measured
Longhorn duration. Longhorn processes the selected claims serially; its first
scheduled run was still pending when these rules were written. Measure native
start/finish times and per-volume completion after real nightly runs. Revise
the UTC deadline expressions and this receipt together if that allowance or
either schedule changes. The 5m failure and 10m missing-metric holds reuse the
existing Longhorn alert policy; they are not measured backup-run durations.
The WAL budget is twice the existing 300s archive timeout. Revise both WAL
expressions if that timeout or the accepted recovery-point lag changes.
Exceeding a budget only alerts: no retry, deletion, restart or retention change
is automated. Annotations identify the deadline/hold, observed timestamp or
pending count where available, and the native status/logs to inspect.

The daily UTC arithmetic compares against the latest scheduled **start whose
completion allowance has expired**, not simply a moving 25h age. Thus a backup
from yesterday afternoon does not conceal today's missed nightly run. For
Longhorn, the generated CronJob must have existed before that due start. Zero
timestamps before the first eligible deadline do not page. A recreated CronJob
starts that first-run guard again; inspect native history during such a change.

### Metrics and failure semantics

CNPG 1.30.1 collects Barman plugin 0.15.1 metrics through the existing instance
exporter on port 9187. Use
`barman_cloud_cloudnative_pg_io_last_available_backup_timestamp` and
`barman_cloud_cloudnative_pg_io_last_failed_backup_timestamp`, scoped to
`zitadel/zitadel-db-monitor`. Live preflight confirmed the successful backup
timestamp on all three instances. The deprecated `cnpg_collector_*` backup
timestamps were zero despite that completed plugin backup; do not use them.
The plugin retains failure history, so failure must be newer than success.
Failures before the plugin starts its backup command may not update the failed
timestamp; the nightly freshness check remains necessary.
See the [pinned plugin metric implementation](https://github.com/cloudnative-pg/plugin-barman-cloud/blob/6216b7dd552f389952d3de77712d9522a79d9548/internal/cnpgi/instance/metrics.go).

WAL checks use only `cnpg_pg_replication_in_recovery == 0`, with native
`cnpg_pg_stat_archiver_last_archived_time`, `last_failed_time` and
`cnpg_collector_pg_wal_archive_status{value="ready"}`. Historical failures on
standbys or an idle database must not page. Missing metrics alert separately.
The CNPG rule group evaluates every 1m and records the last archive timestamp
only while the instance is primary with pending WAL and all required inputs
present. Eleven consecutive samples, 1m apart, prove 10m of pending work; the
11m open range contains those eleven points. The stall alert requires all eleven
and no timestamp change. Promotion or an observed input gap restarts this
observation period. Change the group interval, range and required sample count
together, and rerun the promotion/gap scenarios, if evaluation cadence changes.

Longhorn expected claims are a static allowlist with the exact
[ten-claim scope](../longhorn/README.md#nightly-app-config-backups),
independent of scraped inventory. PVC info identifies each current bound PV;
PV info identifies the Longhorn CSI volume handle. Only that handle can supply
the claim's `longhorn_volume_last_backup_at` timestamp. A retained old volume
with the same PVC name cannot mask a replacement's missing backup. This checks
each volume independently, including partial runs, without covering media,
database volume copies or other unselected claims. Missing PVC/PV inventory,
a deleted claim, or missing native backup metrics triggers the per-claim
missing-metric alert after 10m. Review the allowlist and backup policy together
when deliberately retiring or replacing claims.
For the newly enrolled Digarr and V2 Grafana claims, the stale alert waits until the first
scheduled start after its PVC creation and the existing 1h completion allowance.
If the PVC creation metric is missing, that grace does not apply. Missing
backup metrics still alert after 10m: Longhorn reports zero before the first
successful backup. Other claims retain their existing behavior. Measure the
total serial run after adding Digarr; revise the deadline only if that evidence
and an approved policy change justify it.
The targeted failed-Job alert compares Job creation with the CronJob's
last success so retained old failures clear after a successful run.

After reconciliation, verify both rule groups are loaded and healthy in
Prometheus, the expected-claim recording rule returns exactly the approved
claims, and native backup/WAL timestamps and CronJob metrics are present.
Do not inject a live failure or send a synthetic IRM notification for validation.
Healthy rule evaluation is not proof of future uploads, pruning, restore, or
end-to-end notification delivery.

## Backblaze bucket usage

The `Backblaze B2` Grafana dashboard uses a cached inventory of `nb-hl-backups`.
The pinned official AWS CLI lists **all object versions**, including noncurrent
versions and versions hidden by delete markers. It downloads no backup data and
performs no writes or deletions. Each CLI text query returns page aggregates;
the collector sums every page without an object or page cap.
Each page must include a nonnegative size for every stored version; otherwise
the scan fails without replacing the last good inventory.

Metrics include:

- `backblaze_b2_stored_bytes` and `backblaze_b2_object_versions`, labeled by
  bucket and prefix: empty prefix means the whole bucket; `longhorn/` and
  `cnpg/` identify the existing backup areas. The bucket total includes any
  other prefixes too. Object-version counts exclude delete markers.
- `backblaze_b2_collection_success`: whether the last completed scan succeeded.
- `backblaze_b2_last_success_timestamp_seconds` and
  `backblaze_b2_collection_duration_seconds`: collection freshness and duration.

Collection runs at startup and then sleeps `86400` seconds after each scan.
This daily inventory matches the existing nightly backup workload; it is not a
real-time storage meter. Prometheus scrapes only a local cached file, never the
bucket. Review the interval after measuring actual listing duration and useful
growth frequency. A failed or malformed scan retains the last good totals,
sets success to zero, and logs a value-free diagnostic. Before the first
successful scan, totals are absent rather than a misleading zero.

The cache uses an ephemeral volume. A pod replacement starts a new scan;
Prometheus retains the historical series. The dashboard shows status and age
because a healthy HTTP endpoint alone does not prove fresh collection. No
capacity, cost or paging thresholds are invented by this change. Choose any
future alert budget from measured growth and the owner's storage budget.

### Credential and runtime boundary

The owner approved temporary reuse of the existing Longhorn credential source:
`/kubernetes/Longhorn/AWS_ACCESS_KEY_ID` and
`/kubernetes/Longhorn/AWS_SECRET_ACCESS_KEY`. A separate monitoring
ExternalSecret references those keys without modifying the backup Secret.
The current key still needs bucket-wide version-list permission verified at
rollout. Even though the collector only lists metadata, a compromised collector
inherits any write/delete powers of this shared key. Later, change only this
ExternalSecret's references to a bucket-scoped list-only key; do not rotate the
backup credentials as part of that switch. Once the new Secret is Ready, use a
separately approved monitoring-only rollout to adopt its environment variables;
an ExternalSecret refresh alone does not update an existing process environment.

Both containers run non-root, with read-only root filesystems, no capabilities
and no service-account token. Only the collector receives credential variables.
The HTTP container mounts the aggregate cache read-only. Cilium permits only
Prometheus ingress and the fixed B2 HTTPS endpoint plus its DNS lookup. S3 path
addressing keeps requests on that exact hostname. BusyBox omits Content-Type for
the extensionless file, so the ServiceMonitor explicitly selects the Prometheus
text fallback required by Prometheus 3.

The collector's `25m` CPU / `128Mi` memory requests reuse the existing pinned
AWS CLI bootstrap allocation; the static server reserves `5m` / `16Mi` for a
small cached response. These are initial scheduler requests, not measured B2
requirements or hard caps. They do not fail when exceeded. Measure actual
collection and idle usage before revising requests or adding hard limits.
AWS CLI's standard network timeouts/retries remain unchanged; failed operations
surface through the status metric and diagnostic, not partial inventory.

Listing is not an atomic snapshot while backups change. Stored-version bytes
exclude unfinished multipart uploads and are not an exact invoice or proof of
backup freshness, retention enforcement or a usable restore. No backup policy,
bucket lifecycle, key rotation or application restart is part of this slice.

After an approved rollout, verify the ExternalSecret is Ready without printing
the Secret, the deployment is available, Prometheus discovers the ServiceMonitor
and returns fresh successful aggregates, and the dashboard loads from its
ConfigMap. Local synthetic tests do not verify real credentials, B2 permissions,
network enforcement or live Grafana discovery.

## Proxmox host alerts

Prometheus scrapes node-exporter on pve1, pve2, and pve3 every 30s as job
`proxmox-hosts`, with `instance` set to the host name. The
[host role](../../infrastructure/ansible/README.md#host-metrics) installs the
exporter, and the [UniFi exception](../../infrastructure/terraform-unifi/README.md#proxmox-host-metrics)
opens the path. The
[ScrapeConfig and rules](https://github.com/Nabsku/homelab-manifests/tree/main/platform/kube-prometheus-stack)
are in the public repository.

| Alert | Condition | Hold / severity |
| --- | --- | --- |
| `ProxmoxHostDown` | node-exporter scrape fails | 5m / critical |
| `ProxmoxHostMetricsMissing` | No `proxmox-hosts` targets | 10m / warning |
| `ProxmoxHostRebooted` | Host booted less than 30m ago | immediate / warning |
| `ProxmoxHostLinkFlapping` | More than 2 carrier changes on a `nicN` link in 1h | immediate / warning |
| `ProxmoxNvmeCriticalWarning` | Drive sets any critical-warning bit | immediate / critical |
| `ProxmoxNvmeMediaErrors` | Media error count increases within 1h | immediate / warning |
| `ProxmoxNvmeWearHigh` | Drive reports more than 80% of rated endurance used | immediate / warning |
| `ProxmoxThinPoolDataHigh` / `MetadataHigh` | Thin-pool data or metadata above 80% | immediate / warning |
| `ProxmoxHostCollectorStale` | NVMe or LVM collector file is older than 1h, unreadable or missing | 15m / warning |

Threshold receipts:

- The 5m and 10m holds match the service-health probes.
- The reboot and link alerts cover the unexplained pve1 reboot and pve2 link
  flaps seen before host metrics existed. One flap is two carrier changes.
  Planned reboots also fire; the alert resolves 30m after boot.
- A full thin pool stops writes to every VM disk on that host. On 2026-12-07
  the `local-lvm` pools were at 14%, 52% and 59% data (pve1, pve2, pve3) and
  at most 2% metadata, so 80% leaves time to act. Raise it only with a
  measured fill rate.
- NVMe endurance at 100% is the vendor's rated write limit, not a failure.
  80% leaves time to buy a replacement; revise it from the observed wear rate.
  On 2026-12-07 pve1's drive reported 48% used; pve2 and pve3 reported 4% and 1%.
- The collectors run every 15m (NVMe) and 5m (LVM). The 1h staleness limit
  allows four missed NVMe runs.

The scrape does not cover Proxmox quorum, guest state or storage outside LVM.

## Deliberate non-goals

- No public Internet Grafana or Prometheus route; both remain private LAN and
  tailnet routes.
- No alert receiver credentials in Git.
- No traces or external application probes yet.

Kubernetes Pod logs are configured separately in [logging](../logging/README.md).

An external application probe remains separate from the alerting heartbeat.
Retention and resource values are starting budgets; revise them from measured
series count, storage growth, and component usage after the stack runs.
