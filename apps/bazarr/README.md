# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 482b0a8b2ba9c0c5306d6745b13da237b83f07aa
kustomize build ./apps/bazarr --enable-helm
```
