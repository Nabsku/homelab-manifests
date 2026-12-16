# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 40d2d119c6dd225727675f50e9bee12144cf82b6
kustomize build ./platform/prometheus-auth --enable-helm
```
