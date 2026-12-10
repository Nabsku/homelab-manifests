# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 079f1dda91fac49870ee3ab6979282d925e8b82f
kustomize build ./apps/homepage --enable-helm
```
