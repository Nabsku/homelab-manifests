<div align="center">

# Homelab Manifests

_Kubernetes workloads for my homelab_

[Kubernetes](https://kubernetes.io/) · [Kustomize](https://kustomize.io/) · [Helm](https://helm.sh/) · [Renovate](https://docs.renovatebot.com/)

</div>

---

## Workloads

- [Blackbox Exporter](platform/blackbox-exporter) — HTTP probes for Prometheus.
- [VictoriaLogs](platform/victorialogs) — internal Kubernetes log storage and search through Grafana.

[`cluster`](cluster) is the Argo CD root: Applications, AppProjects, Namespaces
and admission policies. Start a new cluster with the [Argo CD bootstrap](cluster/bootstrap/argocd).

Argo CD renders every Application except `homelab-root` and `argocd` from `main` into the
[`environments/prod`](https://github.com/Nabsku/homelab-manifests/tree/environments/prod)
branch, one directory per Application, and syncs them from there. Only Argo CD writes to that branch.

Keep one YAML document per file and group related resources in
`kustomization.yaml`. The numbered [Cilium bootstrap manifests](platform/cilium/bootstrap)
preserve bootstrap order and are not included in the live Cilium Kustomization.

## Validation

```sh
mise install
mise run validate
```

The task renders every Kustomization, validates resources against their
schemas, applies the [policies](policies), checks Terraform and Ansible, and
scans the Git history for secrets. CI runs the same task on every pull request.
Pull requests that change the rendered manifests get a comment listing the changed
objects; `mise run render-diff` produces the same diff locally.

`mise generate git-pre-commit --write --task=pre-commit` installs a pre-commit
hook that runs the checks that need no rendering: one YAML document per file,
the repository Conftest policies, zizmor, and gitleaks on staged changes. It
takes a few seconds; the rendered checks stay in `mise run validate`.

[`scripts/scan-images.sh`](scripts/scan-images.sh) scans every rendered image
with Grype. It runs after each merge and weekly, and reports findings in the
workflow summary without failing on them.

<sub>Layout inspired by <a href="https://github.com/onedr0p/home-ops">onedr0p/home-ops</a>.</sub>
