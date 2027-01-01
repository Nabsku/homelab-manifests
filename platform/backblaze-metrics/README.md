# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2ced6ba29441dfbb5a10e6eba89bde86a6e8bc02
kustomize build ./platform/backblaze-metrics --enable-helm
```
