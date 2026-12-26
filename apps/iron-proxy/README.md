# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2406ad7d34fa998b46571296380d29576394946e
kustomize build ./apps/iron-proxy --enable-helm
```
