# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6e61b50e357c4fee5d50421458d6ccc15e701ffe
kustomize build ./platform/vmauth --enable-helm
```
