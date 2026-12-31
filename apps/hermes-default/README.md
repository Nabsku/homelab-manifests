# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a63820343341a53ecb48976e57979cd7bc3e4a0e
kustomize build ./apps/hermes-default --enable-helm
```
