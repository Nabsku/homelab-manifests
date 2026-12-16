# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 886af5f69efb65abf21b3fd5948fb5bec81869dc
kustomize build ./apps/homepage --enable-helm
```
