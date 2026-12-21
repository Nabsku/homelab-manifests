# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 29fa7d66e1050c6896f6dceaa9312b7af2710ca1
kustomize build ./platform/tuppr-upgrades --enable-helm
```
