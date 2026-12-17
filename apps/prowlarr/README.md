# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 074f4007d14e2159b4108811594c50e677d5ca97
kustomize build ./apps/prowlarr --enable-helm
```
