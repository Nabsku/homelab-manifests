# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2843757fefc7628d737135df7c60291e34dd0fbe
kustomize build ./platform/envoy-gateway --enable-helm
```
