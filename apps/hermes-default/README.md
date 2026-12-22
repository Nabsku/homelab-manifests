# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 14baeded3c5f196996545c7fd2c3a3d68fde3504
kustomize build ./apps/hermes-default --enable-helm
```
