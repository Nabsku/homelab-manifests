# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8d456f6630325492dc2c5c72484a803bd0729cb2
kustomize build ./apps/hindsight-check --enable-helm
```
