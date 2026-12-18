# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 88de74f479259e171246960e7cdf4209948f6374
kustomize build ./platform/burrito-services --enable-helm
```
