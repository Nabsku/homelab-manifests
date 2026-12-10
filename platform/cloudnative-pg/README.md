# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7ca0261dcb96630b88d0bac0e6711f2ce1efa30b
kustomize build ./platform/cloudnative-pg --enable-helm
```
