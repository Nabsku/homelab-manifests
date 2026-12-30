# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 540918fd4750685e3702bb3fed8bc4613b994838
kustomize build ./apps/hermes-default --enable-helm
```
