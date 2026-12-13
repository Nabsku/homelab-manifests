# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout be1b5825c91f7c6d7bec15f1382fd94d7cbe07ec
kustomize build ./platform/victorialogs --enable-helm
```
