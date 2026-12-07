# Envoy Gateway

This directory is the automated Argo CD application for Envoy Gateway and the
Gateway API platform objects. The repository-wide pruning default remains
disabled; this Application enables scoped pruning so retired route objects are
removed from the Envoy Gateway slice.

## Pinned releases

- Gateway API `v1.6.1`, standard channel.
- Envoy Gateway chart `v1.8.3`, release `eg`.
- Controller image `v1.9.3`; the existing image pins are in `values.yaml`.

Kustomize fetches the upstream `gateway-helm` chart from
`oci://docker.io/envoyproxy`. The chart version and workload image versions are
independent; this conversion does not upgrade either. Chart versions are not
immutable digest references. Workload images remain digest-pinned.

The CRD bundles remain vendored from official GitHub releases, split into one
file per object under gateway-api/ and envoy-gateway-crds/. The SHA-256
receipts for the original bundles are in `release-integrity.json`. The Gateway API YAML has only trailing
whitespace normalized; the receipt records both source and checked-in hashes.

Envoy Gateway's official `install.yaml` embeds Gateway API `v1.5.1`
experimental CRDs. This repository does not use those embedded CRDs. The
chart has CRD installation and Namespace creation disabled. All Gateway API CRDs
come from the separate `v1.6.1` standard bundle. Envoy's separate eight-CRD bundle
and the Namespace remain Git-managed.

The existing Argo Application and Git path remain unchanged. Chart resources and
owned Git resources come from the same Kustomize build, so a source-spec update
cannot race pruning of a removed controller. Argo CD must enable native Helm
inflation before this build can succeed. Without it, generation fails; do not
work around that error by installing a second controller. Chart metadata changes
can still cause a rollout when deployment is separately approved.

`scripts/render.sh` renders this package with the others in an isolated copy and
leaves no chart cache in this directory.

CRDs receive the Argo CD `ServerSideApply=true` sync option because the release
objects exceed the client-side apply annotation budget. This is a
resource-level sync option and is separate from the application's automated
synchronization.

## Scope

The application installs the Envoy Gateway controller, Gateway API CRDs,
Envoy Gateway CRDs, one `GatewayClass/envoy-gateway`, and two Gateway API
front doors:

- `Gateway/envoy-gateway-system/homelab` remains the LAN front door. Its Envoy
  Service is Cilium-managed at `10.10.10.129`.
- `Gateway/envoy-gateway-system/homelab-tailscale` is a separate Envoy data
  plane. Its generated Envoy Service is Tailscale-managed with
  `loadBalancerClass: tailscale`.

Both Gateways have HTTP and HTTPS listeners. The HTTPS listeners use the
`apps-wildcard-tls` Secret issued by cert-manager. Every application
`HTTPRoute` is parented to both Gateways and therefore uses the same canonical
hostname over LAN or Tailscale. No Kubernetes `Ingress` objects are part of
this Gateway API path.

The Tailscale Gateway routes all application hostnames to Services in the
`argocd`, `monitoring`, `zitadel`, `vaultsmith`, `wanderer`, `sabnzbd`, `prowlarr`, and `burrito-system`
namespaces.
Each cross-namespace backend is protected by an explicit `ReferenceGrant`. The
first workload applications must still provide their own routes after their
required ExternalSecrets are Ready.

The Application enables automated pruning and `PruneLast=true` so the
retired alias route is removed after Argo applies the replacement routes.

The Application uses automated sync and self-healing. Cilium, cert-manager,
Tailscale, and the Gateway data planes may become ready
independently; each Gateway and route reports its own status until dependencies
converge.
