# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4751df19850124f9de5152406f634ccfa1eb716e
kustomize build ./apps/hermes-default --enable-helm
```
