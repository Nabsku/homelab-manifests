# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7920efc71582b0181e72ed17662dbfd781c7eebd
kustomize build ./platform/gitops-promoter --enable-helm
```
