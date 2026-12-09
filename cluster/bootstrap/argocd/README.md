# Argo CD bootstrap

Installs Argo CD before the root Application exists. The chart version comes
from [`platform/argocd`](../../../platform/argocd/kustomization.yaml); once `homelab-root` syncs,
the `argocd` Application manages Argo CD.

```sh
version="$(yq '.helmCharts[0].version' platform/argocd/kustomization.yaml)"
helm upgrade --install argocd argo-cd \
  --repo https://argoproj.github.io/argo-helm \
  --version "$version" \
  --namespace argocd \
  --create-namespace \
  --values cluster/bootstrap/argocd/values.yaml
kubectl apply -f cluster/root-application.yaml
```
