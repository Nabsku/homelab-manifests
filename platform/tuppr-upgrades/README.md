# Talos and Kubernetes upgrades

[tuppr](https://tuppr.home-operations.com/) rolls out the versions in these
resources. Renovate proposes the bumps; merging one starts the rollout.

- [`talos-upgrade.yaml`](talos-upgrade.yaml) upgrades Talos on every node
  except `worker-pve1`, one node at a time.
- [`talos-upgrade-worker-pve1.yaml`](talos-upgrade-worker-pve1.yaml) upgrades
  `worker-pve1` with a powercycle, the reboot path verified with its GPU
  attached. Keep its version equal to the cluster plan.
- [`kubernetes-upgrade.yaml`](kubernetes-upgrade.yaml) upgrades Kubernetes
  after any Talos rollout finishes.

Before each node, tuppr waits until every control-plane node and etcd member
is healthy, attached Longhorn volumes are healthy and CloudNativePG clusters
have all instances ready. A failing check holds the rollout; it does not skip
the node. Each node keeps the Image Factory schematic in its machine
configuration, which [Terraform](https://github.com/Nabsku/homelab-gitops/blob/main/infrastructure/terraform/README.md#talos-and-kubernetes-upgrades)
owns.

tuppr does not choose a safe upgrade path: step through Talos minor versions
one at a time. Its admission webhook rejects a target that the running nodes
cannot upgrade to directly, or that does not support the running Kubernetes
version.

Follow a rollout with `kubectl get talosupgrade,kubernetesupgrade` and
`kubectl describe talosupgrade cluster`.
