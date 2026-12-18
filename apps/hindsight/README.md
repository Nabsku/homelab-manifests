# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 302752574ff23d6f6979ab94b1ac8b42b8f07fe2
kustomize build ./apps/hindsight --enable-helm
```
