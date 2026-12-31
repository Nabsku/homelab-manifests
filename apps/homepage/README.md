# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 71f4e6069bd5c0c6746d86002c78d8ff6efa53fb
kustomize build ./apps/homepage --enable-helm
```
