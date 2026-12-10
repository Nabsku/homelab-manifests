# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bfcae50b29dc2f447636cc83c984d3f1205a48e8
kustomize build ./platform/longhorn --enable-helm
```
