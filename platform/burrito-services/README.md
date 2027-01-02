# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 04139583eef105ac17e86db5b023f7b921aa4c86
kustomize build ./platform/burrito-services --enable-helm
```
