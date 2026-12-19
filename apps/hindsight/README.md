# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1d8b07762101a63e711c85ef55ef8da13ffb7fd6
kustomize build ./apps/hindsight --enable-helm
```
