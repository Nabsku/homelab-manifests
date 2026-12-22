# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0a5ed3eac8545241047795f27c29afd6632ec96a
kustomize build ./platform/argo-rollouts --enable-helm
```
