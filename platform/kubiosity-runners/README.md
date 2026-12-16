# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6fcb90abd058e4ffd59748afe9d55d998439fdea
kustomize build ./platform/kubiosity-runners --enable-helm
```
