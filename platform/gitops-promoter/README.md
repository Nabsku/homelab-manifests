# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ec4569ef76f30c1676b00aacc8af64756aeca671
kustomize build ./platform/gitops-promoter --enable-helm
```
