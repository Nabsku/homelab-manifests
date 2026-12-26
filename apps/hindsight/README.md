# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e921750934f4c9383407a859328c68b5d646eab3
kustomize build ./apps/hindsight --enable-helm
```
