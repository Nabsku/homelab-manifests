# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 211fda80d1278a2d46406ba1573b0fca9cc1a65c
kustomize build ./apps/hermes-default --enable-helm
```
