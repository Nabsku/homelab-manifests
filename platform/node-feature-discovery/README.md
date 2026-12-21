# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b1c3f5abd1db160bbae3e97f255340b649ab3b0f
kustomize build ./platform/node-feature-discovery --enable-helm
```
