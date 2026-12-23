# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 446d3d956ad1dba5534de7ab64e4fa48214072b2
kustomize build ./apps/jellystat --enable-helm
```
