# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4e741d4d3d5b635b1efb555be6387c405577879d
kustomize build ./platform/cert-manager --enable-helm
```
