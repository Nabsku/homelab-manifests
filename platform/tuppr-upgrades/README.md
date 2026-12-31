# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b9b0ca1286ee3cc3abab617bdaa8761f6053dc50
kustomize build ./platform/tuppr-upgrades --enable-helm
```
