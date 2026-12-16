# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0e65305028fdba113416786b81127d5ca6baca90
kustomize build ./platform/zitadel --enable-helm
```
