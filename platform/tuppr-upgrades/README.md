# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 395619b699986963d01d168a45c0c7372833c8a7
kustomize build ./platform/tuppr-upgrades --enable-helm
```
