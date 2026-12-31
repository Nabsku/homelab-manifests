# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cd82a8170e94bd85228ec564a8f83f069345ee68
kustomize build ./platform/amd-gpu-dra --enable-helm
```
