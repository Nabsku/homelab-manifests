# Prometheus instant queries

Copy this directory into the consuming application under `components/prometheus-query`. Add `components/prometheus-query` to the consuming Kustomization's `components` list. Set the Deployment annotation `monitoring.homeops.wahner.dev/prometheus-query: "true"` on the Deployment itself. Set the namespace of the generated `prometheus-query` ConfigMap in the parent if it does not set a default namespace. See `platform/argo-rollouts`.

Use `http://127.0.0.1:18090` as the Prometheus base URL. All containers in the Pod can issue instant queries. Do not mix trust levels in one Pod. Reserve port 18090 and the volume names in `sidecar.yaml`.

Each caller needs its own ServiceAccount, monitoring trust bundle, network access to vmauth on 8427, and a matching JWT policy for `/prometheus/api/v1/query`. The component grants none of these. Keep each copy inside its application directory so that source hydration tracks its inputs.
