# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2190c224e130c624c820aff96539d9a55692c778
kustomize build ./platform/envoy-gateway --enable-helm
```
