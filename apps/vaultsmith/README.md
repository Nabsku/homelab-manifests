# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 77e4781973d9c9a692aa1cc21fa941d473afb9d3
kustomize build ./apps/vaultsmith --enable-helm
```
