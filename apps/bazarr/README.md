# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 32994ea5fa8180755e4ec1fdd661cd29152ab92d
kustomize build ./apps/bazarr --enable-helm
```
