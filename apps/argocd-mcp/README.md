# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b1280336036f314cd7debce56e577a243350ab69
kustomize build ./apps/argocd-mcp --enable-helm
```
