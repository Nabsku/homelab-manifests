# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 83aa5161d4a9ae23d7656f5a8ffb91912b70a54e
kustomize build ./apps/hermes-default --enable-helm
```
