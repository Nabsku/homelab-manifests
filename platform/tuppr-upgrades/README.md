# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bcb07b6ea388569fcb6f7a26b54d6a1ec7f87b23
kustomize build ./platform/tuppr-upgrades --enable-helm
```
