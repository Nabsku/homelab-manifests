# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 13a9fbed73e4c57987ffa885de3649ac6a788a12
kustomize build ./platform/cert-manager --enable-helm
```
