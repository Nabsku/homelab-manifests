# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 251c461ca659d47395bfae50199bc26d1323c74b
kustomize build ./platform/envoy-gateway --enable-helm
```
