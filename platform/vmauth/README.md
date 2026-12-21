# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c279a14580f9033aec5be261bf6e444d47db1da2
kustomize build ./platform/vmauth --enable-helm
```
