# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e2a942ad929cfc62ec9a7e70869b9a666da21f69
kustomize build ./apps/executor --enable-helm
```
