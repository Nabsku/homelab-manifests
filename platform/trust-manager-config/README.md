# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 88f7941e568e599b2d6ac362c1f2e7b71dd669ae
kustomize build ./platform/trust-manager-config --enable-helm
```
