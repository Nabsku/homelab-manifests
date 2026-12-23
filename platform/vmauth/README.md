# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 64c3a97f805ca97e12b79c3c164fdba2527c166c
kustomize build ./platform/vmauth --enable-helm
```
