# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 42dfd5143defbee5a3d89a6ed0cb761bde7fb805
kustomize build ./apps/hindsight-rehearsal --enable-helm
```
