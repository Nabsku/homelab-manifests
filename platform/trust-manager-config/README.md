# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0b638ec0acf90f14cf99cb1c326b5d214ee569f6
kustomize build ./platform/trust-manager-config --enable-helm
```
