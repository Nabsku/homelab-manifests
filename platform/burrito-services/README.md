# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 15daafc03a23ca9b2aa543bc49d7d9403f0994b8
kustomize build ./platform/burrito-services --enable-helm
```
