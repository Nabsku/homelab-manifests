# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d2962c48308501f3dd576852b54b1b2a4330c54a
kustomize build ./platform/envoy-gateway --enable-helm
```
