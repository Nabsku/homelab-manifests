# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8473ba3669e25f616703e4cfb151abef0bd4ef6f
kustomize build ./platform/soci-image-repair --enable-helm
```
