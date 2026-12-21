# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 508f82d9e37fc72f37643160d0e442022edf3432
kustomize build ./platform/backblaze-metrics --enable-helm
```
