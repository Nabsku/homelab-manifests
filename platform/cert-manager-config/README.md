# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d55a6d34a554a1c3993c6d9fb9dfa987799f9ce2
kustomize build ./platform/cert-manager-config --enable-helm
```
