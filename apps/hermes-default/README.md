# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout fd22e507cd519561b8651811ebd223b555264670
kustomize build ./apps/hermes-default --enable-helm
```
