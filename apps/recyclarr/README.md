# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 403ed8a722d357d927ba334db576a5f256dc8d1a
kustomize build ./apps/recyclarr --enable-helm
```
