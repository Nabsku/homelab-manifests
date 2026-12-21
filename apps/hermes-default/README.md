# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 844374842883acd7d630da4c434c246b51dbaed8
kustomize build ./apps/hermes-default --enable-helm
```
