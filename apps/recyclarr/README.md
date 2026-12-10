# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 922dd8e5a893858f3ea57cd24b2c06558a209d9d
kustomize build ./apps/recyclarr --enable-helm
```
