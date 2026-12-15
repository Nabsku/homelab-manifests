# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 53f3e0ab340102e32e46b51e5810db25b5faca95
kustomize build ./platform/cilium --enable-helm
```
