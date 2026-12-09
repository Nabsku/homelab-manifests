# Kubernetes Pod logs

Vector reads Pod and container logs from `/var/log/pods` on each Talos node and
sends new records to the internal VictoriaLogs service. In Grafana Explore,
select **VictoriaLogs** and use LogsQL, for example:

```text
namespace:monitoring AND container:grafana AND pod:"POD_NAME"
```

Cluster, namespace and container identify streams. Pod names stay searchable
without creating a stream for each short-lived Pod. Vector does not store Pod
annotations or labels. Log messages may contain credentials or other sensitive
data; no redaction is configured. Anyone with Grafana datasource access can
search them.

Vector runs non-root with read-only log access. Its offsets and first-start
timestamp live in `/var/lib/vector-logs` on each node. It skips records from
before its first start and retains offsets when its Pod is replaced. Do not
run other workloads in `vector-logs`; its admission exception is for those
two host mounts. Vector does not collect Talos service or kernel logs.

This is not a complete archive. Log rotation, Pod deletion, API outages,
backpressure, and loss of node-local state can cause gaps or replay.

## Storage and access

VictoriaLogs uses the retained `longhorn-v2-two` PVC `victorialogs-data-v2`.
The 50Gi request and 15-day retention target carry over Loki's starting budget. Two
Longhorn replicas may need about 100Gi plus overhead; check schedulable space
before adding storage. Actual ingestion and compression determine how long the
volume lasts. The existing `KubePersistentVolumeFillingUp` alerts cover mounted
PVCs. There is no automatic expansion or early deletion under pressure; review
the storage budget if usage trends toward the limit.

The public manifests configure an internal Service, not a public endpoint.
From workload Pods, Cilium permits writes from Vector, queries from Grafana
and scrapes from Prometheus. The local host remains trusted. Do not rely on
Grafana authentication to protect direct access to the unauthenticated
VictoriaLogs API.

## Historical Loki data

Loki is retired and its `loki-storage-v2` volume is deleted. No historical
logs were imported into VictoriaLogs.
