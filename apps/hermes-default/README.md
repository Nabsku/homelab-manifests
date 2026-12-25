# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout db5fcafac289f69828b0ad7322ad4046bc225cea
kustomize build ./apps/hermes-default --enable-helm
```
