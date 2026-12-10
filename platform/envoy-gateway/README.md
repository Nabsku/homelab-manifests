# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9dfee798a00ef9a79fe05a09754d8a745fa8b1d9
kustomize build ./platform/envoy-gateway --enable-helm
```
