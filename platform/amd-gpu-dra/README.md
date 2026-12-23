# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout acca0bcff93dd823c45dd7c22aa42a87e14900b6
kustomize build ./platform/amd-gpu-dra --enable-helm
```
