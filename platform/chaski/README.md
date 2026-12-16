# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e3cc04b0a0e3977c73dedeed7ac9e5525528ef4b
kustomize build ./platform/chaski --enable-helm
```
