# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 361cf8ab40213cfd3250638c95a3e404df5bee94
kustomize build ./apps/grafana --enable-helm
```
