# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 79ad942fb51f4430fc03dd283b7cc9056e6a4782
kustomize build ./platform/vmauth --enable-helm
```
