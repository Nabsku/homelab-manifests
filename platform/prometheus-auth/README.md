# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 730f6f1a82063def42d173d4db7f56b4a5bc0ebe
kustomize build ./platform/prometheus-auth --enable-helm
```
