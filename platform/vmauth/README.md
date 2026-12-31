# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 97c967b44ad85b37a904ec3b46e4d9138d328da7
kustomize build ./platform/vmauth --enable-helm
```
