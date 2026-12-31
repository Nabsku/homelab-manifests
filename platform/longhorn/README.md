# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d6acc47fbbc87c324c27b326999636bd7edf05f1
kustomize build ./platform/longhorn --enable-helm
```
