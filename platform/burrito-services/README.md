# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b7881ed0b79fa4408f63db32bb18eaba66405164
kustomize build ./platform/burrito-services --enable-helm
```
