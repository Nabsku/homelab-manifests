# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0b2b53fddb55761e11ad95c4b61de0b4cbc45fc8
kustomize build ./platform/envoy-gateway --enable-helm
```
