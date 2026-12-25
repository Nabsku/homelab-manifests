# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 896cea67a532c7a222f33f385d9b7803d8c29f8d
kustomize build ./apps/hermes-default --enable-helm
```
