# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 306e0c5800ebc2ced6f402b1133498b7ec3752ad
kustomize build ./platform/argo-rollouts --enable-helm
```
