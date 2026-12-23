# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5319a3cb3e370c896daf33543cbebe6360d708cc
kustomize build ./platform/tuppr-upgrades --enable-helm
```
