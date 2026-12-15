# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d3c98f6a21705e5642af97a68cdac3f2e040bf1a
kustomize build ./platform/envoy-gateway --enable-helm
```
