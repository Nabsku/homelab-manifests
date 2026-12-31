# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5eadd73956852fb6349860ca28fc3078fe9a89f2
kustomize build ./platform/trust-manager --enable-helm
```
