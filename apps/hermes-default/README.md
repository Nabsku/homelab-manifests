# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7a58433421c0c9f3b1771e365cafae4c612fc506
kustomize build ./apps/hermes-default --enable-helm
```
