# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cd65185a204d21f7f05d0ddbf0396488814beb19
kustomize build ./platform/envoy-gateway --enable-helm
```
