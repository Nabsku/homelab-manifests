# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6e18e9a092af8598a870520c2d5e34fd11c2a45c
kustomize build ./platform/vmauth --enable-helm
```
