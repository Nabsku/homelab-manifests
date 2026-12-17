# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b62dbc33ed826076803ed87844811fb1fab179e2
kustomize build ./platform/cilium --enable-helm
```
