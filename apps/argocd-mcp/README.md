# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d4b17914ddaf38ad6b3216626606667131ab21be
kustomize build ./apps/argocd-mcp --enable-helm
```
