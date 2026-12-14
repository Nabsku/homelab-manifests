# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 69d50b34b24dc2c4e11a05e1e2ecd5d1473993f5
kustomize build ./platform/burrito --enable-helm
```
