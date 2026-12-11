# AGENTS.md

Kubernetes desired state and infrastructure code for the homelab. Argo CD hydrates each Application from `main` to `environments/prod-next/<path>` and deploys `environments/prod`, so a merge to `main` rolls out when GitOps Promoter's `Promote <path>` pull request merges. `homelab-root`, `argocd` and `cluster/` deploy straight from `main`.

## Layout

- `apps/` holds workloads people open. `platform/` holds cluster services. `cluster/` is the Argo CD root: Applications, AppProjects, Namespaces and admission policies.
- `infrastructure/` holds the Terraform roots and Ansible playbooks for the Proxmox hosts, Talos machines and UniFi network. They are applied by hand, not by Argo CD.
- `infrastructure/tailscale/policy.hujson` is the tailnet policy. A merge to `main` queues its apply in the `tailscale` environment, which needs approval.
- Each workload directory in `apps/` or `platform/` has an `app.yaml` with the Application name, and an AppProject of the same name in `cluster/projects/`. The `apps` and `platform` ApplicationSets in `cluster/applicationsets/` generate one Application from each `app.yaml`.
- `app.yaml` sets only Application `metadata` and `spec` fields that differ from the ApplicationSet template; lists replace the template's. The destination namespace defaults to the name.
- A separate config Application is allowed only for an operator's own custom resources, such as `cert-manager-config` for ClusterIssuers.
- Put one YAML document in each file.
- Prefer the upstream Helm chart through `helmCharts` in `kustomization.yaml`, then `app-template`. Use raw manifests only for small glue.

## Argo CD

- Enable automated sync and self-heal on every Application. Leave pruning off unless the Application needs it.
- Source Applications from this repository. Charts are rendered by Kustomize, not referenced from Argo CD.
- Hydrate Applications with `spec.sourceHydrator` into their dry source path, such as `apps/grafana/`, on `environments/prod-next/<path>`; only `homelab-root` and `argocd` use `spec.source` and stay plain Applications in `cluster/`. Argo CD hydrates an Application only for commits to `main` that change its directory, so keep everything an Application renders inside that directory. After a change outside it that alters rendering, such as an Argo CD upgrade, set the `argocd.argoproj.io/hydrate: hard` annotation on the affected Applications. Argo CD hydrates each commit to `main` once: an Application that reaches the cluster after its commit was hydrated waits for the next commit.
- `cluster/promotions` renders a GitOps Promoter PromotionStrategy for every `app.yaml`. Every PromotionStrategy environment sets `autoMerge: false`. Its `soak-time`, `cluster-health` and `freeze` checks are advisory; `freeze: true` in `cluster/promotions/values.yaml` marks every promotion pending.
- The ApplicationSets only create and update Applications. Removing an `app.yaml` leaves its Application and resources running until the Application is deleted by hand.
- Give each AppProject only the sources, destinations and kinds its Application uses.
- When a custom resource kind without a built-in Argo CD health check reports status, add a check to `configs.cm` in `platform/argocd/values.yaml` and fixtures in `tests/argocd-health/<group>_<Kind>/`. Degraded means the resource needs intervention; running work and retries are Progressing.

## Workloads

- Attach every HTTPRoute to both the `homelab` and `homelab-tailscale` Gateways. A route meant for only one sets `homelab.wahner.dev/route-scope: lan-only` or `tailnet-only`. Routes are never public.
- Give every workload people open a tile on the homepage dashboard in `apps/homepage/values.yaml`: an entry in `services.yaml` with a `siteMonitor`, and an icon in `custom.js`.
- Every Namespace sets `pod-security.kubernetes.io/enforce`. A `privileged` Namespace also sets `homelab.wahner.dev/privileged-reason`.
- Pin every image the repository sets as `tag@digest`. Pin chart default images in values.
- Prefer setting CPU and memory requests. Run more than one replica only for an availability need, and state it in the pull request.

## Secrets and disclosure

- Never commit plaintext secrets or repository-authored `Secret` resources. Use ExternalSecrets.
- Publish all other configuration, including hostnames, addresses, RBAC and topology. Keep secret values, Terraform state, runbooks and user data out.
- Never add ExternalSecrets write-back: no PushSecret resources, CRDs or RBAC.

## Dependencies

- Renovate must track every chart, image and tool pin. Check new pins with `npx renovate --platform=local --dry-run=extract`.
- Pin validation tools to exact versions in `mise.toml`.

## Validation

```sh
mise install
mise run validate
```

`mise.toml` defines one task per tool; `mise tasks` lists them. CI runs the same task on GitHub-hosted runners. Prefer existing tools to new scripts; add a test only when it catches something validation does not.

## Changes

- Use Conventional Commits, scoped to the Application or tool: `feat(grafana): add the dashboard route`.
- Merge with rebase only.
- Within an approved task, merge after CI passes. Merge Renovate patch and minor updates after CI passes and the changelog shows nothing breaking.
- Never merge a pull request into `environments/prod` unless the owner asks for that pull request. Merging a `Promote <path>` pull request deploys that Application.
- Ask first before merging a major update or a change to stateful workloads, the control plane, networking, storage or authentication.
- Write pull requests with the `visual-pr`, `show-me` and `clean-copy` skills, and check other public text with `clean-copy`.
