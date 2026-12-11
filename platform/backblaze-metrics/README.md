# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6b4f4262d567228b223ea5eb05df5d94a577b05d
kustomize build ./platform/backblaze-metrics --enable-helm
```
