# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3411d9fe9fac3be999b8375cf8949ac06f6f9f37
kustomize build ./platform/topolvm --enable-helm
```
