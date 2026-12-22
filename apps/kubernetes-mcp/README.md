# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e1352c2a1efd91485026eadbfead9e07035b1ba2
kustomize build ./apps/kubernetes-mcp --enable-helm
```
