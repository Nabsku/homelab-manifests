# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1a6fc0ae63c3072dad45c53f257e375f42856029
kustomize build ./apps/grafana --enable-helm
```
