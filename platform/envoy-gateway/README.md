# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5e6cb89aefd99950e263efa913d62e3b6f9a414a
kustomize build ./platform/envoy-gateway --enable-helm
```
