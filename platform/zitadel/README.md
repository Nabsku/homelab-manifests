# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 275a168b82fab459f65529d2738987bc413d9506
kustomize build ./platform/zitadel --enable-helm
```
