# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c99b98cdd55071178421cb09826e452b62bff36c
kustomize build ./platform/zitadel --enable-helm
```
