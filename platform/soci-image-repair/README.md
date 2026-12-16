# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cc8db9ca99e4e6ff7f2de0d81c1b2529dfaf65a8
kustomize build ./platform/soci-image-repair --enable-helm
```
