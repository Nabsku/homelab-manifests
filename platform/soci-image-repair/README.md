# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout baa186f6b7af1377af4ad4a8978caca8e05ad619
kustomize build ./platform/soci-image-repair --enable-helm
```
