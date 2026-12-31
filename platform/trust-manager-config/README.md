# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bb9f5f69f85aa4f204e112281cf6bf0cdfe9cb90
kustomize build ./platform/trust-manager-config --enable-helm
```
