# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 85be94b2d25542cb87a1d7be6a2bae3d538f5fca
kustomize build ./apps/paperless --enable-helm
```
