# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f348d02ce08a22c1b5d18c44f2bc28cbbe9c92c1
kustomize build ./platform/node-feature-discovery --enable-helm
```
