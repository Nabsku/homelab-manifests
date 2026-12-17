# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 84635a860d46a1379f3d22ecca4b56f122703240
kustomize build ./platform/cilium-networking --enable-helm
```
