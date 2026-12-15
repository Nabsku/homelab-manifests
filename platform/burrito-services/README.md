# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 88f639da8700c018a4626a86fd367869ccf4c527
kustomize build ./platform/burrito-services --enable-helm
```
