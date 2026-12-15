# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4b8bc15cb52e6d77df427d54fbb70e8a127fdc77
kustomize build ./platform/burrito-services --enable-helm
```
