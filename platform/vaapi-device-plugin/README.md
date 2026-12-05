# VA-API device plugin

This plugin advertises one `devic.es/vaapi` per eligible worker with
`/dev/dri/renderD128`. It allocates only that DRM render device. The
plugin runs as UID 0 to register with kubelet, without Linux capabilities
or a service-account token. Deploy it in a dedicated namespace that permits
the required host mounts.

The cluster must set `feature.node.kubernetes.io/vaapi-candidate=true`
on eligible nodes. A trusted Node Feature Discovery rule can match Intel
display hardware with `i915` loaded, or AMD display hardware with
`amdgpu` loaded. The label selects candidates; the plugin still checks
for the render device before advertising it.

Before removing the plugin, remove all `devic.es/vaapi` resource requests
and verify the affected workloads run without it. Remove the DaemonSet and
verify that its Pods are gone before removing the worker label.
