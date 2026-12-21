# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0976c497db24843a8d78cf46bed759cb9e5a4c4e
kustomize build ./platform/envoy-gateway --enable-helm
```
