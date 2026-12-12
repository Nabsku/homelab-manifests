# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1f2f31bfef7d301630e31f223ef259fd0e59d8ee
kustomize build ./platform/gitops-promoter --enable-helm
```
