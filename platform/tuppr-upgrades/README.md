# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c376a4cee47a6d33632dd6611fe6c6ef279e10e0
kustomize build ./platform/tuppr-upgrades --enable-helm
```
