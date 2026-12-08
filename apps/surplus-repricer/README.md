# Surplus repricer

The image is pinned by digest in the private `ghcr.io/nabsku/surplus-repricer`
package. The pull Secret reuses the existing read-only GHCR token; verify its
access to the package during rollout.

The Rust worker monitors every seller offer and may reprice only the embedded
`gpt-6-luna-decisions` authorization in `cost_multiplier` mode. The other 17
policy offers remain excluded from writes. Sale checks and discount caps remain
in the binary; underlying market-book generation age is not verified.

## Runtime and credentials

When enabled, one Recreate replica runs `--watch --apply` as UID/GID `65532`,
with a read-only root filesystem, no service-account token and no inbound
listener or route.
CPU/memory caps and shutdown deadlines are not inferred from the small synthetic
fixture. The Kubernetes default termination grace has not been validated for
a complete drain; an interrupted attempt remains held for manual review rather
than being reset on restart.

The credential-free `--ready` probe uses a process-owned lock on the ephemeral
`/run/repricer` volume. Failed sweeps and holds remain unready until a complete
success; price changes remain in the logs. The existing `KubePodNotReady` rule
alerts after 15 minutes of continuous unready status. It is not a liveness probe
or a guarantee of notification delivery, and a running sweep has no watchdog.
The 5-second probe timeout matches the existing Jellystat convention; twelve
Linux/amd64 emulated exec probes took at most 117.19 ms including Docker
overhead. This is not a Kubernetes load distribution. Sustained timeouts make
the Pod unready; inspect node load and remeasure before revising the timeout.

ESO reads Homelab / Production (`prod`) key
`/kubernetes/SurplusRepricer/SURPLUS_SELLER_KEY` through `homelab-infisical`
and materializes `Secret/surplus-repricer`; the Pod injects only its
`SURPLUS_SELLER_KEY` entry. Provisioning that new remote key remains a separate
authorized operation. No key value belongs in Git, output or image layers.
Egress permits CoreDNS queries and HTTPS only to
`api.surplusintelligence.ai` and `www.surplusintelligence.ai`.

The retained claim mounts at `/state`, not `/state/repricer`. The Pod's fsGroup
makes the parent writable; Worker creates its own UID-owned mode-0700 child and
locks it. Preserve the directory and every status, pending, control and intent
file across restarts. Do not copy TypeScript state into this schema, relax child
permissions, delete evidence or create a second state directory to bypass a hold.

## Conditional storage exception and sizing

The original 2026-11-16 deployment used one repricer-only `1Gi` RWO claim,
`surplus-repricer-state`, on existing `longhorn-v2`: three replicas, hard node
anti-affinity, Retain and WaitForFirstConsumer. Provision only after checking
healthy workers, physical space and scheduled headroom.

The existing volume now targets one replica. If that copy is lost, stop
automatic repricing and reconcile the last attempt against the seller state
before resuming. Do not bypass a pending hold by creating an empty claim.

Sizing receipt, 2026-11-16: Worker caps each encoded status file at `1MiB`; a
previous observed status was `27,561` bytes. One network-isolated failed live
sweep produced `2,120` total state-file bytes, excluding filesystem metadata.
These are small observed/synthetic snapshots, not real-workload maxima, a bound
on all state files or a CSI test. The approved `1Gi` starting quota matches the
small configuration claims used elsewhere here. Three copies add up to `3Gi`
of logical replica scheduling at initial provisioning; one copy schedules
`1Gi`. Neither value is reserved physical or rebuild space.

Watch claim use, backing-disk free space and Longhorn replica health. A status
exceeding the per-file tripwire is rejected; extra disk does not fix that report
limit. A full claim or failed persistence can stop the worker and require
reconciliation. Stop the writer, preserve state and diagnostics, measure the
cause, then approve measured expansion or separately reviewed cleanup. Do not
automatically enlarge the claim, weaken the tripwire or delete control evidence.
Retained replicas are not backups; no backup or host-failover proof is supplied.

## Deployment gates and rollback

Before provisioning, recheck current main and verify all three storage
workers/disks Ready and Schedulable with room for one extra `1Gi` copy each.
Keep the writer scaled to zero during initial verification. Use a temporary
storage probe without seller credentials or requests to bind and check the
claim, then verify image pull, ESO synchronization, state permissions,
persistence/lock behavior and Cilium policy before enabling the writer.
At initial provisioning, require three healthy RW replicas after binding;
the class permits degraded creation, so `Bound` alone is not sufficient.

Keep the Mac scheduler disabled and unloaded and verify no Mac repricer process
or other writer is running. Recreate, RWO and a local advisory lock are not
cross-host fencing. Never force-delete a partitioned writer or force-attach its
volume to resume elsewhere without first establishing that the old process and
attachment are stopped/fenced. Live CSI/node-loss behavior remains unverified.

For rollback, stop the Kubernetes writer through approved GitOps changes and
verify that it is gone before considering any other writer. Retain the claim,
PV and all state; do not reset an interrupted hold or automatically re-enable
the Mac scheduler. Repeated restart is not recovery.

Run `./scripts/validate.sh` for repository rendering/static validation. Those
checks do not provision the key, publish an image, exercise the seller API or
prove runtime, CSI durability, quota headroom, graceful-drain timing or fencing.
