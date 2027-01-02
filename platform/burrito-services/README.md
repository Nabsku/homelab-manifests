# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 78b55f578c3296ac770822fd2558ca1deece0f5e
kustomize build ./platform/burrito-services --enable-helm
```
