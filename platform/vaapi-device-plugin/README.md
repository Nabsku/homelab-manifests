# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b5ed095fdc629fe42b58a3c32d32f586e2aa8331
kustomize build ./platform/vaapi-device-plugin --enable-helm
```
