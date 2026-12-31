# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f5dec46326f8900d9c1b98f7a425f3f5906b76af
kustomize build ./platform/vmauth --enable-helm
```
