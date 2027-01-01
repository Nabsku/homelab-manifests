# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 354eadca8d1e61b8963da2fdcd09ae7eb94eed5f
kustomize build ./apps/hermes-default --enable-helm
```
