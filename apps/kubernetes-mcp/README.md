# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c7f128b6a4089386f99a97d381f8d9941e2f0aa4
kustomize build ./apps/kubernetes-mcp --enable-helm
```
