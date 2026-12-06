<div align="center">

# Homelab Manifests

_Kubernetes workloads for my homelab_

[Kubernetes](https://kubernetes.io/) · [Kustomize](https://kustomize.io/) · [Helm](https://helm.sh/) · [Renovate](https://docs.renovatebot.com/)

</div>

---

## Workloads

- [Blackbox Exporter](apps/blackbox-exporter) — HTTP probes for Prometheus.
- [VictoriaLogs](apps/victorialogs) — internal Kubernetes log storage and search through Grafana.

Keep one YAML document per file and group related resources in
`kustomization.yaml`. The numbered [Cilium bootstrap manifests](platform/cilium/bootstrap)
preserve bootstrap order and are not included in the live Cilium Kustomization.

## Validation

```sh
mise install
mise exec -- ./scripts/validate.sh
```

The script renders every Kustomization, validates resources against their
schemas, applies the [policies](policies), and scans the Git history for secrets.
CI runs the same script on every pull request.

<sub>Layout inspired by <a href="https://github.com/onedr0p/home-ops">onedr0p/home-ops</a>.</sub>
