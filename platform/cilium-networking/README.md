# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c8bc4edd3f973701ae261315b2e1d973184753a4
kustomize build ./platform/cilium-networking --enable-helm
```
