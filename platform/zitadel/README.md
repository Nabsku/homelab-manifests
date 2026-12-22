# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 736ae38d0303f7c816cedef72c59bf548bedba32
kustomize build ./platform/zitadel --enable-helm
```
