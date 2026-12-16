# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0f26b7289cbcfe697906cd588315e1bf334fc370
kustomize build ./platform/argo-rollouts --enable-helm
```
