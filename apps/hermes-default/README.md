# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 48218ab39f598342408b07f3882e8fe57c5cc7e2
kustomize build ./apps/hermes-default --enable-helm
```
