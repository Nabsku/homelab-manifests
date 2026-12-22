# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b8fb9c63f71e9fd7a5227387e433a7dd27a0b5f8
kustomize build ./platform/zitadel --enable-helm
```
