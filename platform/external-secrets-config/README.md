# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 97560784a8863149cd3985af48cc7671e91089d0
kustomize build ./platform/external-secrets-config --enable-helm
```
