# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout df3d5e768af44c896a4cbdfa098731e96ef563df
kustomize build ./platform/cilium --enable-helm
```
