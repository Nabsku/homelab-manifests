# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1da36d11c811e926790305b14e76d6d2da617d59
kustomize build ./apps/sonarr --enable-helm
```
