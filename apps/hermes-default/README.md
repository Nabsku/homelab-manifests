# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c693caf26e8d98841716bfdc058565890a7779d5
kustomize build ./apps/hermes-default --enable-helm
```
