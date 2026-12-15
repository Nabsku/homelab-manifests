# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7858ba83a66df0de1571fbadf3204a8bfbb65243
kustomize build ./platform/backblaze-metrics --enable-helm
```
