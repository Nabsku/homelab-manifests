# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 95ae4b1e67c9c17a430611031245344135d3d4db
kustomize build ./platform/kubiosity-ci-runners --enable-helm
```
