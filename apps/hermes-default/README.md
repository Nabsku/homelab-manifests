# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2591fa2dab428ec0a9572bdb7d2d6adf15c6b5bc
kustomize build ./apps/hermes-default --enable-helm
```
