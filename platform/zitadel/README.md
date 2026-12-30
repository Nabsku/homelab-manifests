# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 999e1832ac2edcb9e658b85f2d8ba7472591a8bc
kustomize build ./platform/zitadel --enable-helm
```
