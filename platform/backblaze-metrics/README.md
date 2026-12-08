# Backblaze bucket metrics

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

## Credential and runtime boundary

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
