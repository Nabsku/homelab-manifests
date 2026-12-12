# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 46b0a9d6ba59859a4089543a7412969113bfefe5
kustomize build ./platform/gitops-promoter --enable-helm
```
