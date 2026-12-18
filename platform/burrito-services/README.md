# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8aa48e0fde79c7fe63e3861690dbb280ac6fc484
kustomize build ./platform/burrito-services --enable-helm
```
