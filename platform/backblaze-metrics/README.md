# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout be2db9d88e6b67ebad58cfdb259e351dd920a976
kustomize build ./platform/backblaze-metrics --enable-helm
```
