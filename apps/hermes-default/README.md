# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2d59871c81285b7d3d27366361c0d6d145590cd7
kustomize build ./apps/hermes-default --enable-helm
```
