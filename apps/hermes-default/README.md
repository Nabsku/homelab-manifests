# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7df7961faf476fa03f8c140f55454959fb293869
kustomize build ./apps/hermes-default --enable-helm
```
