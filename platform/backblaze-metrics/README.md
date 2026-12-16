# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ed6bc496de5dc5f9001ad7fb742947fc26ff515c
kustomize build ./platform/backblaze-metrics --enable-helm
```
