# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8770072f7989aee0fdd8d0b567aebd360a55c615
kustomize build ./platform/cert-manager --enable-helm
```
