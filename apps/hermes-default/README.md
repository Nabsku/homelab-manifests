# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e1a8ffc5abc2f6bb6348f44ae7601f57a4199845
kustomize build ./apps/hermes-default --enable-helm
```
