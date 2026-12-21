# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b94933d0fcd17d382bf128da3ccf196a22507d79
kustomize build ./platform/cilium --enable-helm
```
