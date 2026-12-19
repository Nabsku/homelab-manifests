# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 485f85e75bc29a95471a1d9c66d965702f336778
kustomize build ./platform/backblaze-metrics --enable-helm
```
