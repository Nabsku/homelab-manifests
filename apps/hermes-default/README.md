# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bb1ba884471eaf73d8e5eb33a7d0c705c36e0638
kustomize build ./apps/hermes-default --enable-helm
```
