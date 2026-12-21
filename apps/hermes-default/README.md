# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f02393843e0cb32ceb4d17d90e35cc733ec5ed1b
kustomize build ./apps/hermes-default --enable-helm
```
