# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9ebf47cf2cb0f6c9a1cbe930fd9426dc79f7680f
kustomize build ./platform/burrito-services --enable-helm
```
