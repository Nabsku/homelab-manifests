# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a4d9d45f044dcabae484e55d1ca8010aadf6f261
kustomize build ./apps/radarr --enable-helm
```
