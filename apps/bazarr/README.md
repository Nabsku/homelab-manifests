# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d3c88d96afc98ac1e6e395d3e905d5fff0e0798f
kustomize build ./apps/bazarr --enable-helm
```
