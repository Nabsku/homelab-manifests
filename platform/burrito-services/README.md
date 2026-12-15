# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4a04a0a23768595881f4496141794ed9494f11fa
kustomize build ./platform/burrito-services --enable-helm
```
