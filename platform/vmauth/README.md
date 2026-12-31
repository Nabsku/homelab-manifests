# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c0eee5f5d692ca33017514eed5137941d2a21a04
kustomize build ./platform/vmauth --enable-helm
```
