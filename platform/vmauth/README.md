# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3558a169abda705d3826393c43e0eee1c016fb27
kustomize build ./platform/vmauth --enable-helm
```
