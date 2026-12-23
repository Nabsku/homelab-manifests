# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout dfd804ad468c0b4fc9f3ff2d69ec16d3f92ddd0e
kustomize build ./apps/hermes-default --enable-helm
```
