# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8f42ded7734d868666c15774cf52f726be62f0c0
kustomize build ./apps/argocd-mcp --enable-helm
```
