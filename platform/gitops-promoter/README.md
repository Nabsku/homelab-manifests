# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5c92b550265732acbf4b5638881911bf8d661e8b
kustomize build ./platform/gitops-promoter --enable-helm
```
