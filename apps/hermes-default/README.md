# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c498d6fc1e4ddb1483b413a4ab9e6a88081940a3
kustomize build ./apps/hermes-default --enable-helm
```
