# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 79177a529d5c187f36a5b14b5d82410cfea9d643
kustomize build ./platform/amd-gpu-dra --enable-helm
```
