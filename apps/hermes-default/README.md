# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a9a85b1dd5ded8b5d96ee2fdd410805068571174
kustomize build ./apps/hermes-default --enable-helm
```
