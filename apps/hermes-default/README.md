# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout fb761b68d3cfe8c789cd4e9e8b308a5e25629570
kustomize build ./apps/hermes-default --enable-helm
```
