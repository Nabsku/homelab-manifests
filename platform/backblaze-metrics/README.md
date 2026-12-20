# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout dbc327e16d7d5c989e8de35ca93c6f6bc5b3c0d4
kustomize build ./platform/backblaze-metrics --enable-helm
```
