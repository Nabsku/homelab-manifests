# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6a5535000d97f1329353504fc9fd6e9937a184a8
kustomize build ./apps/sonarr --enable-helm
```
