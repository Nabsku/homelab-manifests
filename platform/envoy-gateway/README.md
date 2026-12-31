# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 03b487c99a18b3736e9bac5ef4b6c5a5b76b9217
kustomize build ./platform/envoy-gateway --enable-helm
```
