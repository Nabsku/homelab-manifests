# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 672aa2f231eb75464eabc1fcc1e43e8f0e3d1207
kustomize build ./platform/burrito --enable-helm
```
