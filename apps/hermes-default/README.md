# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5305e6787b004285871e1ac7f7b1c1fbb5c716ea
kustomize build ./apps/hermes-default --enable-helm
```
