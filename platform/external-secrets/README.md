# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3d1bf3490da08beca271a87e626eda443b2e1879
kustomize build ./platform/external-secrets --enable-helm
```
