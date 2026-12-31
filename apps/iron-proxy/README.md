# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2d652ac2a4ffc9ff634243fde4307e9b9909185e
kustomize build ./apps/iron-proxy --enable-helm
```
