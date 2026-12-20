# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 536f87c0e7fa47bea555d1ebb660597b5a3921f4
kustomize build ./apps/hindsight --enable-helm
```
