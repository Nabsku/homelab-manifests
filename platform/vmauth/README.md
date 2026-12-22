# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 04373155b54c8705cfc0648969da6215facac989
kustomize build ./platform/vmauth --enable-helm
```
