# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8a3add2dc5adae1bf5230685a7bea5bd57e63b79
kustomize build ./apps/bazarr --enable-helm
```
