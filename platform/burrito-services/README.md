# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 325326c3633882ddfcf809f70761c5027dbf04ca
kustomize build ./platform/burrito-services --enable-helm
```
