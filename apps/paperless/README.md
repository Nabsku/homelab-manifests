# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9e3b1955ceeee1ebc630ab69098482ebabb1f5bd
kustomize build ./apps/paperless --enable-helm
```
