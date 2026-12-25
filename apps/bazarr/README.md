# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e50b11b653f29f94efd698aff5779556fa7d5331
kustomize build ./apps/bazarr --enable-helm
```
