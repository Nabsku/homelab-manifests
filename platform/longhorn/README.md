# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2750a7c1e338ce9669d25d21f4c924c357c3450f
kustomize build ./platform/longhorn --enable-helm
```
