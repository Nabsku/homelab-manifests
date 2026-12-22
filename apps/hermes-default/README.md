# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ec3c19fa4f048b9f14c1e73d77fd9600c39f47a0
kustomize build ./apps/hermes-default --enable-helm
```
