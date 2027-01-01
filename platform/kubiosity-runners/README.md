# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cc96dc3138ffe15c95107c6f92c1e21ddfde2ab1
kustomize build ./platform/kubiosity-runners --enable-helm
```
