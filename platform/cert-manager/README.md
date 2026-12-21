# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a3ca88633c16b3e4ea6f2a3928398a037d661128
kustomize build ./platform/cert-manager --enable-helm
```
