# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1483e7d2043aa141e7f5a9985be2dcb7bfa4dda7
kustomize build ./platform/external-secrets --enable-helm
```
