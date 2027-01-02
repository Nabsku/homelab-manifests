# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 82de9d32342012e387483dcb386a12cad5bb16e4
kustomize build ./platform/burrito-services --enable-helm
```
