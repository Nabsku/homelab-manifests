# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 749c4ab1b339eb243a3037985d63de261ea1dcb2
kustomize build ./platform/longhorn --enable-helm
```
