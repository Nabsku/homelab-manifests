# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout df15260a95c291a47509a85513120d54528e3e54
kustomize build ./platform/vmauth --enable-helm
```
