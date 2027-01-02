<div align="center">

# Homelab Manifests

_Kubernetes workloads for my homelab_

[Kubernetes](https://kubernetes.io/) · [Kustomize](https://kustomize.io/) · [Helm](https://helm.sh/) · [Renovate](https://docs.renovatebot.com/)

</div>

---

## Layout

- [`apps/`](apps) — user-facing workloads.
- [`platform/`](platform) — cluster services and admission policies.
- [`cluster/`](cluster) — Argo CD root: Applications, ApplicationSets, AppProjects, Namespaces, and GitOps Promoter strategies. Start a new cluster with [Argo CD bootstrap](cluster/bootstrap/argocd/README.md).
- [`infrastructure/`](infrastructure) and [`terraform/`](terraform) — Proxmox, Talos, UniFi, Tailscale, and ZITADEL infrastructure code.

Argo CD hydrates every Application except `homelab-root` and `argocd` from `main` into `environments/prod-next/<path>`, and GitOps Promoter opens a `Promote <path>` pull request to deploy into [`environments/prod`](https://github.com/Nabsku/homelab-manifests/tree/environments/prod).

Each Application promotes independently, so a change that tightens a policy or removes an exception lands in its own pull request after the workloads it depends on are promoted.

An Application with `promotion: auto` in its `app.yaml` merges its promotion pull request itself between 08:00 and 20:00 (Europe/Berlin) once no critical alert is firing; the rest wait for a manual merge. `freeze: true` in [`cluster/promotions/values.yaml`](cluster/promotions/values.yaml) holds every promotion.

## Validation

```sh
mise install
mise run validate
```

The task renders every Kustomization, validates resources against their
schemas, applies the [policies](policies), checks Terraform and Ansible, and
scans the Git history for secrets. CI runs the same task on every pull request.
Ansible syntax checks require only `ansible-core`. The Proxmox network role
[vendors one module](infrastructure/ansible/roles/proxmox-host-network/VENDOR.md).

Pull requests that change the rendered manifests get a comment listing the changed
objects; `mise run render-diff` produces the same diff locally.

For an existing Deployment, [set `replay: local`](tests/upgrade/README.md)
in `app.yaml` to opt in. Once merged, affected source PRs get an advisory
check per app. Each check uses the base branch's enrollment and tools to install
the proposed merge in a fresh kind cluster and run the app's smoke test.
The workflow saves the Chainsaw report as a run artifact. Production PRs
test the upgrade from the deployed revision in the required
[`Production replay` check](tests/upgrade/README.md#rendered-promotions).

`mise generate git-pre-commit --write --task=pre-commit` installs a pre-commit
hook that checks the staged contents of changed YAML files for one document
per file. It also runs the repository Conftest policies, zizmor, and gitleaks
on staged changes. `mise run validate` keeps the full YAML and render checks.

Same-repository pull requests reuse the render diff to scan only references absent from
the base, once per reference. No new references means no Grype job. Nightly and
manual scans cover all images, including tags whose contents changed without a
manifest edit. Findings are advisory; failures to scan fail the scan job.

<sub>Layout inspired by <a href="https://github.com/onedr0p/home-ops">onedr0p/home-ops</a>.</sub>
