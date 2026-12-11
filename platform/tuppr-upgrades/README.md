# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 328c51a71f7a2a2a23ca5df6eb8d45c0e548b950
kustomize build ./platform/tuppr-upgrades --enable-helm
```
