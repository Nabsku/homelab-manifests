# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1406bfc6b7827a691b327d5cf5c3af4c66737526
kustomize build ./apps/hermes-default --enable-helm
```
