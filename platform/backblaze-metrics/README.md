# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8bb628ad823b01604a4ae165d142d3770f10d90c
kustomize build ./platform/backblaze-metrics --enable-helm
```
