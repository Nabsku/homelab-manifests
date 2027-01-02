# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ed969a4c0b1bce2206c16bbe6ff2b2cdc18d9260
kustomize build ./platform/kyverno --enable-helm
```
