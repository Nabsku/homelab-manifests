# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6c11ad9d3f965036e5c6fbd2d3688ab94913973f
kustomize build ./apps/argocd-mcp --enable-helm
```
