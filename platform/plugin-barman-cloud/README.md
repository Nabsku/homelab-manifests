# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d5221782b350da0a9184a5a660882eb434ab7d8d
kustomize build ./platform/plugin-barman-cloud --enable-helm
```
