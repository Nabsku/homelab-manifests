# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1c70cec67a66f1fbb5aaa6e5592eb839579f41e1
kustomize build ./platform/burrito-services --enable-helm
```
