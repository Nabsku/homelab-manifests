# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f77f03a332785f6fa64957fe34fe7067f6b72858
kustomize build ./apps/prowlarr --enable-helm
```
