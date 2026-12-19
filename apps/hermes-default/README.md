# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 345fe996b4efee7c5becf7a7dfa9a6bfb12b22c9
kustomize build ./apps/hermes-default --enable-helm
```
