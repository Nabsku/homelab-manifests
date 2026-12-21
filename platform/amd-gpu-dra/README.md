# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 932fd7d20f6b7ae68f4111ef32f673dec793151d
kustomize build ./platform/amd-gpu-dra --enable-helm
```
