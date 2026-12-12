# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 56c688d4c9ecb6c7d33d32c3f0480a1b75dc70a6
kustomize build ./platform/zitadel --enable-helm
```
