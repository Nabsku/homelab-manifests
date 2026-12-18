# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9a46d0591f6e18cd778844043a9a7081295c1d00
kustomize build ./apps/prowlarr --enable-helm
```
