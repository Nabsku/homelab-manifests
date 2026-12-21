# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 07ba456f5a36fdbb8d192cfab384b285e0993615
kustomize build ./platform/envoy-gateway --enable-helm
```
