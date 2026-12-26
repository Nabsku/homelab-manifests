# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d1570b61d571c3d6fde87c584fba9dcea84b9fd0
kustomize build ./apps/hindsight-check --enable-helm
```
