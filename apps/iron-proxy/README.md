# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a9fabd3af702d0b6cacdda8f74b7810890d3a49f
kustomize build ./apps/iron-proxy --enable-helm
```
