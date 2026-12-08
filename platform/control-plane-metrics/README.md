# Verified control-plane metrics

One node-local Envoy Pod terminates verified TLS for the existing controller-
manager and scheduler ServiceMonitors. The real components stay on
`127.0.0.1:10257` and `127.0.0.1:10259`; Envoy binds only the node IPv4 address
on those same ports. Existing Services, target labels, bearer credentials and
delegated component authorization remain unchanged.

## Trust and renewal

The existing `letsencrypt-cloudflare` ClusterIssuer issues separate certificates
for `controller-manager.metrics.homeops.wahner.dev` and
`scheduler.metrics.homeops.wahner.dev`. These are service identities shared by
the selected nodes, not per-node identities. DNS-01 requires no public address
record or public metrics exposure, but issuance discloses the names through
certificate transparency. Do not reuse the application wildcard or kubelet key.

Cert-manager rotates both certificate and key in ordinary Kubernetes Secrets.
Envoy filesystem SDS watches each whole Secret mount directory, including the
kubelet's atomic `..data` symlink replacement. The SDS ConfigMap also watches
its parent directory. Individual-file `subPath` mounts would break renewal.
No certificate is copied into Talos or Terraform state, and no renewal sidecar,
SDS server or control-plane restart is needed.

Prometheus verifies the service DNS name while connecting to the node IP. Its
ServiceMonitor removes the chart's Kubernetes-CA default and uses the image's
system public roots. Never disable certificate verification as a recovery step.
The [Promstack Helm values](https://github.com/Nabsku/homelab-manifests/blob/main/platform/kube-prometheus-stack/values.yaml)
set `ca: null` in both TLS maps to remove the chart's default Kubernetes CA.
Keep the explicit nulls in the values file: an ApplicationSet template patch
would remove them from an inline `valuesObject`. Verify the loaded
configuration, not only a local render.
The existing CSR approver remains limited to `kubernetes.io/kubelet-serving`.

The upstream TLS hop is deliberately **unverified loopback** to the fixed local
component. Local host processes remain trusted. This design protects the bearer
token across the network; it is not independent end-to-end TLS on the host.
Envoy forwards authorization unchanged for the controller-manager and scheduler
GET `/metrics` routes. No forward proxy, access log, admin listener, API token,
RBAC, host PID/IPC, hostPath or privileged container is configured.

Host networking requires a Pod Security exception, isolated in this namespace.
The container is non-root, drops capabilities and uses a read-only rootfs.
Secret files use mode `0440` with fsGroup `65532`. Ordinary Pod NetworkPolicy
does not isolate host-network Pods. Keep `control-plane-metrics-host` enforced;
its `ens18` coverage and local-host trust boundary still apply.

The full bootstrap is a literal container argument so kubelet expands the
Downward API `$(NODE_IP)` value. It is not an environment variable sourced from
a ConfigMap: that would not recursively expand the address. The AMD64 image
is pinned to upstream Envoy `v1.40.2`'s platform manifest. Certificate updates
use SDS, not Envoy process hot restart. TCP readiness is only a coarse listener
check; verify actual TLS scrapes, not Pod readiness alone.

## Etcd metrics

Talos runs etcd outside Kubernetes, so the chart's etcd Pod selector does not
discover it. The headless Service selects the host-network Envoy Pods, and its
ServiceMonitor supplies the `kube-etcd` targets for the existing alert rules.

Prometheus uses the existing verified controller-manager TLS listener and Cilium
host policy on port 10257. The only etcd route is GET `/etcd-metrics`, rewritten
to `/metrics` on `127.0.0.1:2381` with authorization stripped. The monitor sends
no bearer token. No etcd client credentials are needed, and the proxy does not
reach the etcd client or peer listener. Unmatched paths and methods return 404.

Enable the Talos loopback listener on one member at a time, checking quorum and
the member's health and bind address before proceeding. Confirm the listeners and
existing host policy before enabling the scrape. Verify all etcd targets and the
existing scheduler and controller-manager targets, and verify that the scrape
path is blocked from outside the monitoring trust boundary.

## Initial resource budget

The local qualification on 2026-11-04 ran the exact AMD64 image under ARM64
emulation. After TLS/authentication checks, certificate reload and 40 fixture
scrapes, Docker reported 54.13 MiB and 0.75% of one CPU (7.5m). This is one
post-load sample, not a peak, native capacity measurement or scrape-latency
distribution. The qualification receipt is retained outside Git.

Requests of 128 MiB and 100m reserve headroom above that sample; they are not
usage caps. The 256 MiB memory limit is an initial tripwire, more than four
times the sampled usage, to contain this additional control-plane workload.
There is no CPU limit or arbitrary connection-count cap. If memory exceeds the
limit, the proxy can be OOMKilled and its scrapes fail; the real components
remain on loopback. Inspect native Pod termination state and memory metrics,
measure steady/reload usage on AMD64, and revise both the resource values and
this receipt before increasing the budget. Emulated CPU numbers do not justify
production throttling.

## Rollout and rollback

The preparation and trust-fix changes were staged before initial activation.
The proxy catalog entry automatically creates the Certificates and DaemonSet.
The DaemonSet selects `cp-pve1`, `cp-pve2` and `cp-pve3` by name. Workers stay
excluded. Before adding a node, verify that its real components listen only on
loopback and that Cilium enforces `control-plane-metrics-host` on its host
interface. Changing affinity rolls the existing proxy Pods, not the real
control-plane components.

The initial staged rollout uses steps 1–4. For single-node reactivation,
restrict the affinity to that node before adding the catalog entry.

1. Refresh node health, coordination and the exact imported host policy. Agree
   any remaining firewall qualification separately. The previous temporary-
   listener test was inconclusive and its run-once budget is spent.
2. Stage the Prometheus TLS verification values and the localhost Terraform
   source first, without activating the new proxy Application. Verify the
   rendered and loaded client TLS configuration. Do not run Terraform apply:
   the real components already listen on loopback. The source correction
   prevents a later foundation apply from colliding with Envoy's sockets.
3. After staging passes and exact live approval, use a separate reviewed change
   to add `clusters/home/private/app-catalog/git-apps/control-plane-metrics.yaml`
   with the catalog entry below. Its merge activates automatic synchronization.
   The initial revision selected cp-pve2 only; keep that restriction until
   first-node acceptance. Do not include activation in the preparation change.
   Missing certificate Secrets must hold container startup. Confirm the served
   public certificate name/chain, successful authenticated metrics and retained
   authentication/authorization failure responses. No token or private key
   belongs in logs or evidence.
4. Verify allowed and denied paths under the unchanged host policy, and check
   protected workload health. Repeat these checks when expanding the affinity.
   Do not infer firewall success from a synthetic fixture or a same-node probe.
5. Observe actual cert-manager renewal and kubelet projection, comparing public
   certificate fingerprints with the Certificate status. A forced renewal is
   a separate approved issuance, not part of normal verification. Failure may
   leave an old certificate loaded until expiry: inspect Certificate conditions,
   served expiry and Envoy reload errors rather than trusting Ready alone.

Activation-only catalog entry:

```yaml
name: control-plane-metrics
destination:
  server: https://kubernetes.default.svc
  namespace: control-plane-metrics
source:
  repoURL: https://github.com/Nabsku/homelab-manifests.git
  path: platform/control-plane-metrics
  targetRevision: main
syncOptions: []
```

For rollback, remove or stop only these proxy workloads through reviewed source
and explicit cleanup. Pruning is disabled, so deleting Git resources alone is
not cleanup. Leave the real listeners on loopback, retain host-firewall
enforcement and Prometheus verification, and accept missing metrics rather than
falling back to insecure TLS. Do not delete retained certificates implicitly.

## Qualification boundary

Use the repository's existing validation for declarative state. A separate
local fixture exercise qualifies the pinned Envoy binary's TLS authentication,
key permissions, routing and atomic certificate reload. It uses no cluster
credentials. An emulated AMD64 container on ARM64 is not production capacity
evidence, and a simulated Secret update is not proof of live cert-manager or
kubelet renewal. Live deployment and renewal remain unverified until separately
approved checks produce evidence.
