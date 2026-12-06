# Argo CD bootstrap

Installs Argo CD before the root Application exists. The chart version comes
from [`argocd.yaml`](../../applications/argocd.yaml); once `homelab-root` syncs,
that Application manages Argo CD.

```sh
version="$(yq '.spec.source.targetRevision' cluster/applications/argocd.yaml)"
helm upgrade --install argocd argo-cd \
  --repo https://argoproj.github.io/argo-helm \
  --version "$version" \
  --namespace argocd \
  --create-namespace \
  --values cluster/bootstrap/argocd/values.yaml
kubectl apply -f cluster/root-application.yaml
```
