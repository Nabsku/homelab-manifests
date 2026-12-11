# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 39b5ae5f2dc8c727a67caf94e72cd6d5d0751272
kustomize build ./platform/gitops-promoter --enable-helm
```
