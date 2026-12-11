# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2f5082a7977367c5fb6efea515afb479e0618bb7
kustomize build ./platform/cilium --enable-helm
```
