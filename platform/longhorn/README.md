# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9e0f995dc289db42715c7e841e907d778c73efa5
kustomize build ./platform/longhorn --enable-helm
```
