# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9a5cf09db3f98fef3e48383aeebc5799ad34709b
kustomize build ./apps/hermes-default --enable-helm
```
