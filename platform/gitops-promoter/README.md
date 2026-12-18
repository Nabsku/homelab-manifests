# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout af28fc144282bfe511fa85d8354d56082ae74136
kustomize build ./platform/gitops-promoter --enable-helm
```
