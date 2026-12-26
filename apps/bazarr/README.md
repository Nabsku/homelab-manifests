# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2a8be97925f1e78d256de30759beae2a9ba198a8
kustomize build ./apps/bazarr --enable-helm
```
