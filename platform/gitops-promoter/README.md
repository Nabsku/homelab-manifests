# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d053aedf099ff78c58a5f808a4a3e6075b8ca7f3
kustomize build ./platform/gitops-promoter --enable-helm
```
