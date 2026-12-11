# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1e12366dc4860a354524394e61fa15e5502e6827
kustomize build ./platform/envoy-gateway --enable-helm
```
